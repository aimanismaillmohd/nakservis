<?php

namespace Tests\Feature;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\Payout;
use App\Models\Service;
use App\Models\SupplierProfile;
use App\Models\User;
use App\Services\Payments\TestGateway;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

/** In-app notifications for each step of a job (ADR 0009). */
class NotificationTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $supplierUser;

    private SupplierProfile $supplier;

    private Service $service;

    private Area $area;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-10 10:00', 'Asia/Kuala_Lumpur')); // Thursday

        $this->customer = User::factory()->customer()->create();
        $this->customer->customerProfile()->create(['full_name' => 'Siti Aminah', 'preferred_language' => 'en']);
        $this->service = Service::factory()->create(['name' => 'Chemical wash']);
        $this->area = Area::factory()->create(['name' => 'Cheras']);
        $this->supplierUser = User::factory()->supplier()->create();
        $this->supplier = $this->supplierUser->supplierProfile()->create([
            'business_name' => 'Ahmad Cool', 'contact_name' => 'Ahmad', 'preferred_language' => 'en', // these tests read English
        ]);
        $this->supplier->forceFill(['verification_status' => VerificationStatus::Approved, 'verified_at' => now()->subDay()])->save();
        $this->supplier->services()->attach($this->service);
        $this->supplier->areas()->attach($this->area);
        $this->supplier->availabilities()->create(['day_of_week' => 6, 'start_time' => '09:00', 'end_time' => '18:00']);
    }

    /** @return list<string> titles, newest first */
    private function titles(User $user): array
    {
        return array_column($this->actingAs($user)->getJson('/api/v1/notifications')->assertOk()->json('data'), 'title');
    }

    private function book(): string
    {
        return $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $this->service->id, 'area_id' => $this->area->id, 'address' => 'No. 12', 'preferred_date' => '2026-12-12',
        ])->assertCreated()->json('data.id');
    }

    /** Moves the clock on, as real steps happen minutes apart. */
    private function later(): void
    {
        $this->travel(1)->minute();
    }

    public function test_each_step_of_a_job_notifies_the_other_side(): void
    {
        $bookingId = $this->book();
        $this->later();
        $this->assertSame(['New job invitation'], $this->titles($this->supplierUser));
        $invitation = $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications')->json('data.0');
        $this->assertSame('invitation', $invitation['kind']);
        $this->assertSame($bookingId, $invitation['booking_id']);
        $this->assertSame('Chemical wash in Cheras on Sat 12 Dec. Reply within 2 hours or it goes to another supplier.', $invitation['body']);

        $inv = $this->supplier->invitations()->firstOrFail();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/invitations/{$inv->id}/accept", ['visit_time' => '10:00'])->assertOk();
        $this->later();
        $q = $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$bookingId}/quotations", [
            'items' => [['description' => 'Chemical wash', 'quantity' => 1, 'unit_price_sen' => 20000]],
        ])->json('data.quotations.0.id');
        $this->later();

        $paymentId = $this->actingAs($this->customer)
            ->postJson("/api/v1/customer/bookings/{$bookingId}/quotations/{$q}/pay", ['method' => 'tng'])->json('data.payment_id');
        $this->postJson('/api/v1/payments/callback/test', [
            'payment_id' => $paymentId, 'outcome' => 'paid', 'reference' => 'TNG-1',
            'signature' => TestGateway::sign($paymentId, 'paid', 'TNG-1'),
        ])->assertOk();
        $this->later();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$bookingId}/start")->assertOk();
        $this->later();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$bookingId}/complete")->assertOk();
        $this->later();
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$bookingId}/review", ['rating' => 5, 'comment' => 'Very tidy'])->assertCreated();
        $this->later();

        $admin = User::factory()->admin()->create();
        $payout = Payout::firstOrFail();
        $this->actingAs($admin)->postJson("/api/v1/admin/payouts/{$payout->id}/paid", ['reference' => 'IBG-9'])->assertOk();

        $this->assertSame(['Job done', 'Work has started', 'Quotation received: RM 200.00', 'Ahmad Cool took your booking'], $this->titles($this->customer));
        $this->assertSame(['Payout sent: RM 150.00', 'New review: 5 stars', 'Customer paid RM 200.00', 'New job invitation'], $this->titles($this->supplierUser));
    }

    public function test_inbox_counts_unread_and_marks_read_for_its_owner_only(): void
    {
        $this->book();
        $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications/unread-count')->assertOk()->assertJsonPath('data.unread_count', 1);
        $id = $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications')->assertJsonPath('meta.unread_count', 1)->json('data.0.id');

        // The customer cannot read the supplier's notice
        $this->actingAs($this->customer)->postJson("/api/v1/notifications/{$id}/read")->assertNotFound();

        $this->actingAs($this->supplierUser)->postJson("/api/v1/notifications/{$id}/read")->assertOk()->assertJsonPath('data.id', $id);
        $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.unread_count', 0);

        $this->book(); // a second booking: a second invitation
        $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.unread_count', 1);
        $this->actingAs($this->supplierUser)->postJson('/api/v1/notifications/read-all')->assertOk()->assertJsonPath('data.unread_count', 0);
        $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.unread_count', 0);
    }

    public function test_cancel_and_verification_notices(): void
    {
        $bookingId = $this->book();
        $inv = $this->supplier->invitations()->firstOrFail();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/invitations/{$inv->id}/accept", ['visit_time' => '10:00'])->assertOk();
        $this->later();
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$bookingId}/cancel", ['reason' => 'Changed my mind'])->assertOk();
        $this->assertSame('Booking cancelled', $this->titles($this->supplierUser)[0]);
        $this->assertNotContains('Booking cancelled', $this->titles($this->customer), 'not told about their own cancel');

        $applicant = User::factory()->supplier()->create();
        $profile = $applicant->supplierProfile()->create(['business_name' => 'Bersih', 'contact_name' => 'Nurul', 'preferred_language' => 'en']);
        $profile->forceFill(['verification_status' => VerificationStatus::Pending, 'submitted_at' => now()])->save();
        $admin = User::factory()->admin()->create();
        $this->actingAs($admin)->postJson("/api/v1/admin/suppliers/{$profile->id}/reject", ['reason' => 'SSM number does not match.'])->assertOk();
        $notice = $this->actingAs($applicant)->getJson('/api/v1/notifications')->json('data.0');
        $this->assertSame(['not_verified', 'Your profile was not approved', 'SSM number does not match.'], [$notice['kind'], $notice['title'], $notice['body']]);
    }

    public function test_signed_out_users_have_no_inbox(): void
    {
        $this->getJson('/api/v1/notifications')->assertUnauthorized();
    }
}
