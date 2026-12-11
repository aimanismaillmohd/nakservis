<?php

namespace Tests\Feature\Booking;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\BookingInvitation;
use App\Models\Service;
use App\Models\SupplierProfile;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class BookingMatchingTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private Service $service;

    private Area $area;

    protected function setUp(): void
    {
        parent::setUp();
        // Wednesday 10 Dec 2026, 10:00 in Kuala Lumpur.
        $this->travelTo(Carbon::parse('2026-12-10 10:00', 'Asia/Kuala_Lumpur'));

        $this->customer = User::factory()->customer()->create();
        $this->customer->customerProfile()->create(['full_name' => 'Siti Aminah']);
        $this->service = Service::factory()->create();
        $this->area = Area::factory()->create();
    }

    /** An approved supplier who matches unless told otherwise. */
    private function supplier(string $name, array $overrides = []): SupplierProfile
    {
        $user = User::factory()->supplier()->create(['phone' => '+6012'.random_int(1000000, 9999999)]);
        $profile = $user->supplierProfile()->create(['business_name' => $name, 'contact_name' => $name]);
        $profile->forceFill([
            'verification_status' => $overrides['status'] ?? VerificationStatus::Approved,
            'verified_at' => $overrides['verified_at'] ?? now()->subDays(10),
        ])->save();
        if ($overrides['service'] ?? true) {
            $profile->services()->attach($this->service);
        }
        if ($overrides['area'] ?? true) {
            $profile->areas()->attach($this->area);
        }
        foreach ($overrides['days'] ?? range(0, 6) as $day) {
            $profile->availabilities()->create(['day_of_week' => $day, 'start_time' => '09:00', 'end_time' => '18:00']);
        }

        return $profile;
    }

    private function book(array $overrides = []): TestResponse
    {
        return $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $this->service->id,
            'area_id' => $this->area->id,
            'address' => 'No. 12, Jalan Melati 3, Taman Melawati, 53100 Kuala Lumpur',
            'preferred_date' => '2026-12-12', // Saturday
            'notes' => 'Aircond drips water.',
            ...$overrides,
        ]);
    }

    private function pendingInvitation(Booking|string $booking): ?BookingInvitation
    {
        $id = $booking instanceof Booking ? $booking->id : $booking;

        return BookingInvitation::where('booking_id', $id)->where('status', 'pending')->first();
    }

    public function test_booking_invites_one_matching_supplier(): void
    {
        $match = $this->supplier('Match');
        $this->supplier('Wrong area', ['area' => false]);
        $this->supplier('No service', ['service' => false]);
        $this->supplier('Not approved', ['status' => VerificationStatus::Pending]);
        $this->supplier('Weekdays only', ['days' => [1, 2, 3, 4, 5]]);

        $response = $this->book()->assertCreated()
            ->assertJsonPath('data.status', 'matching')
            ->assertJsonPath('data.preferred_date', '2026-12-12')
            ->assertJsonMissingPath('data.supplier');

        $this->assertMatchesRegularExpression('/^NKS-[2-9A-HJ-NP-Z]{6}$/', $response->json('data.reference'));
        $invitations = BookingInvitation::all();
        $this->assertCount(1, $invitations);
        $this->assertSame($match->id, $invitations[0]->supplier_profile_id);
        $this->assertTrue($invitations[0]->expires_at->equalTo(now()->addHours(2)));
        $this->assertSame(1, AuditLog::where('action', 'booking.created')->count());
    }

    public function test_no_matching_supplier_means_no_supplier(): void
    {
        $this->supplier('Wrong area', ['area' => false]);

        $this->book()->assertCreated()->assertJsonPath('data.status', 'no_supplier');
    }

    public function test_preferred_date_must_be_tomorrow_to_fourteen_days_ahead(): void
    {
        $this->book(['preferred_date' => '2026-12-10'])->assertJsonValidationErrors('preferred_date');
        $this->book(['preferred_date' => '2026-12-25'])->assertJsonValidationErrors('preferred_date');
        $this->book(['preferred_date' => '2026-12-24'])->assertCreated();
    }

    public function test_inactive_service_or_area_is_rejected(): void
    {
        $this->service->update(['is_active' => false]);
        $this->area->update(['is_active' => false]);

        $this->book()->assertJsonValidationErrors(['service_id', 'area_id']);
    }

    public function test_customer_needs_a_name_and_has_an_open_booking_limit(): void
    {
        $this->supplier('Match');
        $this->customer->customerProfile->update(['full_name' => null]);
        $this->book()->assertStatus(409);

        $this->customer->customerProfile->update(['full_name' => 'Siti']);
        $this->book()->assertCreated();
        $this->book()->assertCreated();
        $this->book()->assertCreated();
        $this->book()->assertStatus(409);
    }

    public function test_supplier_sees_the_job_but_not_the_address_until_accepting(): void
    {
        $supplier = $this->supplier('Match');
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);

        $this->actingAs($supplier->user)->getJson('/api/v1/supplier/invitations')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.booking.reference', $booking['reference'])
            ->assertJsonPath('data.0.booking.notes', 'Aircond drips water.')
            ->assertJsonMissingPath('data.0.booking.address');

        // Outside working hours on Saturday.
        $this->actingAs($supplier->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '19:00'])
            ->assertJsonValidationErrors('visit_time');

        $this->actingAs($supplier->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:30'])
            ->assertOk()
            ->assertJsonPath('data.status', 'accepted')
            ->assertJsonPath('data.visit_time', '10:30')
            ->assertJsonPath('data.address', 'No. 12, Jalan Melati 3, Taman Melawati, 53100 Kuala Lumpur')
            ->assertJsonPath('data.customer.name', 'Siti Aminah')
            ->assertJsonPath('data.customer.phone', $this->customer->phone);

        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$booking['id']}")
            ->assertJsonPath('data.status', 'accepted')
            ->assertJsonPath('data.supplier.business_name', 'Match')
            ->assertJsonPath('data.supplier.phone', $supplier->user->phone);

        $this->actingAs($supplier->user)->getJson('/api/v1/supplier/jobs')
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.reference', $booking['reference']);
        $this->assertSame(1, AuditLog::where('action', 'booking.accepted')->count());
    }

    public function test_declining_invites_the_next_supplier_until_none_are_left(): void
    {
        $first = $this->supplier('First', ['verified_at' => now()->subDays(30)]);
        $second = $this->supplier('Second', ['verified_at' => now()->subDays(5)]);
        $booking = $this->book()->json('data');

        $invitation = $this->pendingInvitation($booking['id']);
        $this->assertSame($first->id, $invitation->supplier_profile_id, 'longest-verified goes first when equally busy');

        $this->actingAs($first->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/decline", ['reason' => 'Fully booked'])
            ->assertOk()->assertJsonPath('data.status', 'declined');
        $next = $this->pendingInvitation($booking['id']);
        $this->assertSame($second->id, $next->supplier_profile_id);

        $this->actingAs($second->user)->postJson("/api/v1/supplier/invitations/{$next->id}/decline")->assertOk();
        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$booking['id']}")
            ->assertJsonPath('data.status', 'no_supplier');
    }

    public function test_less_busy_suppliers_are_invited_first(): void
    {
        $busy = $this->supplier('Busy', ['verified_at' => now()->subDays(30)]);
        $quiet = $this->supplier('Quiet', ['verified_at' => now()->subDays(5)]);
        $earlier = $this->book()->json('data');
        $this->assertSame($busy->id, $this->pendingInvitation($earlier['id'])->supplier_profile_id);

        $later = $this->book()->json('data');

        $this->assertSame($quiet->id, $this->pendingInvitation($later['id'])->supplier_profile_id);
    }

    public function test_an_unanswered_invitation_expires_after_two_hours(): void
    {
        $first = $this->supplier('First', ['verified_at' => now()->subDays(30)]);
        $second = $this->supplier('Second');
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);

        $this->travel(119)->minutes();
        $this->artisan('bookings:expire-invitations')->assertSuccessful();
        $this->assertSame('pending', $invitation->fresh()->status->value);

        $this->travel(2)->minutes();
        $this->actingAs($first->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:00'])
            ->assertStatus(409)->assertJsonPath('message', 'This invitation has expired.');

        $this->assertSame('expired', $invitation->fresh()->status->value);
        $this->assertSame($second->id, $this->pendingInvitation($booking['id'])->supplier_profile_id);
    }

    public function test_invitation_never_runs_past_the_start_of_the_preferred_day(): void
    {
        $this->supplier('Match');
        $this->travelTo(Carbon::parse('2026-12-10 23:00', 'Asia/Kuala_Lumpur'));

        $booking = $this->book(['preferred_date' => '2026-12-11'])->json('data');

        $expires = $this->pendingInvitation($booking['id'])->expires_at;
        $this->assertTrue($expires->equalTo(Carbon::parse('2026-12-11 00:00', 'Asia/Kuala_Lumpur')));

        $this->travel(61)->minutes();
        $this->artisan('bookings:expire-invitations');
        $this->assertSame('no_supplier', Booking::find($booking['id'])->status->value);
    }

    public function test_after_five_suppliers_the_booking_stops_matching(): void
    {
        foreach (range(1, 6) as $i) {
            $this->supplier("Supplier {$i}");
        }
        $booking = $this->book()->json('data');

        foreach (range(1, 5) as $i) {
            $invitation = $this->pendingInvitation($booking['id']);
            $this->actingAs($invitation->supplier->user)
                ->postJson("/api/v1/supplier/invitations/{$invitation->id}/decline")->assertOk();
        }

        $this->assertNull($this->pendingInvitation($booking['id']));
        $this->assertSame('no_supplier', Booking::find($booking['id'])->status->value);
    }

    public function test_other_suppliers_and_customers_cannot_see_it(): void
    {
        $match = $this->supplier('Match');
        $other = $this->supplier('Other', ['area' => false]);
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);

        $this->actingAs($other->user)->getJson("/api/v1/supplier/invitations/{$invitation->id}")->assertNotFound();
        $this->actingAs($other->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:00'])
            ->assertNotFound();

        $stranger = User::factory()->customer()->create();
        $this->actingAs($stranger)->getJson("/api/v1/customer/bookings/{$booking['id']}")->assertNotFound();
        $this->actingAs($match->user)->getJson("/api/v1/supplier/jobs/{$booking['id']}")->assertNotFound();
    }

    public function test_customer_can_cancel_and_the_invitation_is_withdrawn(): void
    {
        $supplier = $this->supplier('Match');
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);

        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$booking['id']}/cancel", ['reason' => 'Fixed it myself'])
            ->assertOk()->assertJsonPath('data.status', 'cancelled')->assertJsonPath('data.cancelled_by', 'customer');

        $this->assertSame('withdrawn', $invitation->fresh()->status->value);
        $this->actingAs($supplier->user)->getJson('/api/v1/supplier/invitations')->assertJsonCount(0, 'data');
        $this->actingAs($supplier->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:00'])
            ->assertStatus(409);
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$booking['id']}/cancel")->assertStatus(409);
    }

    public function test_cancelling_an_accepted_booking_hides_contact_details_again(): void
    {
        $supplier = $this->supplier('Match');
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);
        $this->actingAs($supplier->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:00']);

        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$booking['id']}/cancel")->assertOk();

        $this->actingAs($supplier->user)->getJson("/api/v1/supplier/jobs/{$booking['id']}")
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonMissingPath('data.customer');
    }

    public function test_admin_sees_the_invitation_history_and_can_cancel_with_a_reason(): void
    {
        $this->supplier('First', ['verified_at' => now()->subDays(30)]);
        $this->supplier('Second');
        $booking = $this->book()->json('data');
        $invitation = $this->pendingInvitation($booking['id']);
        $this->actingAs($invitation->supplier->user)->postJson("/api/v1/supplier/invitations/{$invitation->id}/decline", ['reason' => 'Too far']);
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->getJson('/api/v1/admin/bookings?status=matching')
            ->assertOk()->assertJsonPath('data.0.reference', $booking['reference']);

        $this->actingAs($admin)->getJson("/api/v1/admin/bookings/{$booking['id']}")
            ->assertJsonCount(2, 'data.invitations')
            ->assertJsonPath('data.invitations.0.status', 'declined')
            ->assertJsonPath('data.invitations.0.decline_reason', 'Too far')
            ->assertJsonPath('data.invitations.1.status', 'pending')
            ->assertJsonPath('data.customer.name', 'Siti Aminah');

        $this->actingAs($admin)->postJson("/api/v1/admin/bookings/{$booking['id']}/cancel")->assertJsonValidationErrors('reason');
        $this->actingAs($admin)->postJson("/api/v1/admin/bookings/{$booking['id']}/cancel", ['reason' => 'Duplicate booking'])
            ->assertOk()->assertJsonPath('data.cancelled_by', 'admin');
    }
}
