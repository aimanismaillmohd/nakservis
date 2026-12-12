<?php

namespace Tests\Feature\Booking;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\Quotation;
use App\Models\Service;
use App\Models\SupplierProfile;
use App\Models\User;
use App\Services\Payments\TestGateway;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

/** Sprint 3: quotation → pay (approves) or decline → start → complete → review (ADR 0006, 0007). */
class JobFlowTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $supplierUser;

    private SupplierProfile $supplier;

    private string $bookingId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-10 10:00', 'Asia/Kuala_Lumpur'));

        $this->customer = User::factory()->customer()->create();
        $this->customer->customerProfile()->create(['full_name' => 'Siti Aminah']);
        $service = Service::factory()->create();
        $area = Area::factory()->create();

        $this->supplierUser = User::factory()->supplier()->create();
        $this->supplier = $this->supplierUser->supplierProfile()->create(['business_name' => 'Ahmad Cool', 'contact_name' => 'Ahmad']);
        $this->supplier->forceFill(['verification_status' => VerificationStatus::Approved, 'verified_at' => now()->subDay()])->save();
        $this->supplier->services()->attach($service);
        $this->supplier->areas()->attach($area);
        $this->supplier->availabilities()->create(['day_of_week' => 6, 'start_time' => '09:00', 'end_time' => '18:00']);

        $this->bookingId = $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $service->id, 'area_id' => $area->id, 'address' => 'No. 12, Jalan Melati', 'preferred_date' => '2026-12-12',
        ])->assertCreated()->json('data.id');
        $invitation = $this->supplier->invitations()->firstOrFail();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/invitations/{$invitation->id}/accept", ['visit_time' => '10:00'])->assertOk();
    }

    private function quote(array $items = [['description' => 'Chemical wash (1.0 hp)', 'quantity' => 2, 'unit_price_sen' => 12000]], ?string $note = null)
    {
        return $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/quotations", ['items' => $items, 'note' => $note]);
    }

    /** Pays the quotation with the test provider: checkout, then the provider's signed notification. */
    private function pay(string $quotationId, string $outcome = 'paid', string $method = 'fpx')
    {
        $paymentId = $this->customerPost("/quotations/{$quotationId}/pay", ['method' => $method])->assertCreated()->json('data.payment_id');
        $ref = $outcome === 'paid' ? 'REF-'.substr($paymentId, 0, 8) : '';

        return $this->postJson('/api/v1/payments/callback/test', [
            'payment_id' => $paymentId, 'outcome' => $outcome, 'reference' => $ref ?: null,
            'signature' => TestGateway::sign($paymentId, $outcome, $ref),
        ])->assertOk();
    }

    private function customerPost(string $path, array $body = [])
    {
        return $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$this->bookingId}{$path}", $body);
    }

    public function test_full_job_from_quotation_to_review(): void
    {
        $this->quote([
            ['description' => 'Chemical wash (1.0 hp)', 'quantity' => 2, 'unit_price_sen' => 12000],
            ['description' => 'Gas top-up', 'quantity' => 1, 'unit_price_sen' => 8050],
        ], 'Price includes transport.')
            ->assertOk()
            ->assertJsonPath('data.quotations.0.status', 'pending')
            ->assertJsonPath('data.quotations.0.total_sen', 32050)
            ->assertJsonPath('data.quotations.0.items.0.amount_sen', 24000);

        // The customer sees it and pays, which approves it.
        $q = $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")
            ->assertJsonPath('data.quotations.0.note', 'Price includes transport.')->json('data.quotations.0.id');
        $this->pay($q);
        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")
            ->assertJsonPath('data.quotations.0.status', 'approved')
            ->assertJsonPath('data.payment.status', 'paid')->assertJsonPath('data.payment.method', 'fpx');
        $this->customerPost("/quotations/{$q}/pay", ['method' => 'tng'])->assertConflict();

        // No more quotations once approved; start, then complete.
        $this->quote()->assertConflict();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/complete")->assertConflict();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")
            ->assertOk()->assertJsonPath('data.status', 'in_progress')->assertJsonPath('data.customer.name', 'Siti Aminah');
        $this->customerPost('/cancel')->assertConflict()->assertJsonPath('message', fn ($m) => str_contains($m, 'paid for this job'));
        $this->customerPost('/review', ['rating' => 5])->assertConflict();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/complete")
            ->assertOk()->assertJsonPath('data.status', 'completed')->assertJsonPath('data.final_amount_sen', 32050);

        // Review once; it counts towards the supplier's rating.
        $this->customerPost('/review', ['rating' => 6])->assertJsonValidationErrors('rating');
        $this->customerPost('/review', ['rating' => 4, 'comment' => 'Neat and on time.'])
            ->assertCreated()->assertJsonPath('data.review.rating', 4);
        $this->customerPost('/review', ['rating' => 5])->assertConflict();
        $this->actingAs($this->supplierUser)->getJson('/api/v1/supplier/profile')
            ->assertJsonPath('data.rating.average', 4)->assertJsonPath('data.rating.count', 1);

        // Jobs move from upcoming to past.
        $this->actingAs($this->supplierUser)->getJson('/api/v1/supplier/jobs')->assertJsonCount(0, 'data');
        $this->actingAs($this->supplierUser)->getJson('/api/v1/supplier/jobs?scope=past')->assertJsonCount(1, 'data');

        $this->assertSame(
            ['quotation.sent', 'payment.started', 'payment.paid', 'quotation.approved', 'booking.started', 'booking.completed', 'review.created'],
            AuditLog::whereIn('action', ['quotation.sent', 'payment.started', 'payment.paid', 'quotation.approved', 'booking.started', 'booking.completed', 'review.created'])
                ->orderBy('created_at')->orderBy('id')->pluck('action')->all(),
        );
    }

    public function test_declined_quotation_can_be_revised_and_a_new_one_replaces_a_pending_one(): void
    {
        $first = $this->quote()->json('data.quotations.0.id');
        $this->customerPost("/quotations/{$first}/decline", ['reason' => 'Too expensive'])
            ->assertOk()->assertJsonPath('data.quotations.0.status', 'declined')->assertJsonPath('data.quotations.0.decline_reason', 'Too expensive');

        $second = $this->quote([['description' => 'Chemical wash', 'quantity' => 2, 'unit_price_sen' => 10000]])->json('data.quotations.0.id');
        $third = $this->quote([['description' => 'Chemical wash', 'quantity' => 2, 'unit_price_sen' => 9500]])->json('data.quotations.0.id');

        $this->assertSame('replaced', Quotation::find($second)->status->value);
        $this->customerPost("/quotations/{$second}/pay", ['method' => 'fpx'])->assertConflict();
        $this->pay($third, 'paid', 'tng');

        // Starting without approval is refused on another booking state; here it works.
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")->assertOk();
    }

    public function test_quotation_rules(): void
    {
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")
            ->assertConflict()->assertJsonPath('message', 'Wait for the customer to pay for your quotation before starting.');
        $this->quote([])->assertJsonValidationErrors('items');
        $this->quote([['description' => 'x', 'quantity' => 0, 'unit_price_sen' => 100]])->assertJsonValidationErrors('items.0.quantity');
        $this->quote([['description' => 'x', 'quantity' => 999, 'unit_price_sen' => 5_000_000]])->assertJsonValidationErrors('items');

        for ($i = 0; $i < 5; $i++) {
            $this->quote()->assertOk();
        }
        $this->quote()->assertConflict();
    }

    public function test_only_the_booking_owner_and_its_supplier_can_act(): void
    {
        $q = $this->quote()->json('data.quotations.0.id');

        $otherCustomer = User::factory()->customer()->create();
        $this->actingAs($otherCustomer)->postJson("/api/v1/customer/bookings/{$this->bookingId}/quotations/{$q}/pay", ['method' => 'fpx'])->assertNotFound();

        $otherSupplier = User::factory()->supplier()->create();
        $otherSupplier->supplierProfile()->create([]);
        $this->actingAs($otherSupplier)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/quotations", [
            'items' => [['description' => 'x', 'quantity' => 1, 'unit_price_sen' => 1]],
        ])->assertNotFound();

        // A quotation id from another booking is not found under this booking.
        $other = Booking::create(['customer_id' => $this->customer->id, 'service_id' => Service::factory()->create()->id, 'area_id' => Area::factory()->create()->id, 'address' => 'x', 'preferred_date' => '2026-12-13']);
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$other->id}/quotations/{$q}/pay", ['method' => 'fpx'])->assertNotFound();
    }

    public function test_cancelling_withdraws_a_pending_quotation_and_admin_can_cancel_a_started_job(): void
    {
        $q = $this->quote()->json('data.quotations.0.id');
        $this->customerPost('/cancel', ['reason' => 'Changed my mind'])->assertOk();
        $this->assertSame('withdrawn', Quotation::find($q)->status->value);
        $this->customerPost("/quotations/{$q}/pay", ['method' => 'fpx'])->assertConflict();

        // Another booking, started: only an admin can cancel it.
        $booking = Booking::findOrFail($this->bookingId);
        $booking->forceFill(['status' => 'in_progress', 'cancelled_at' => null, 'cancelled_by' => null, 'cancel_reason' => null, 'started_at' => now()])->save();
        $admin = User::factory()->admin()->create();
        $this->actingAs($admin)->postJson("/api/v1/admin/bookings/{$this->bookingId}/cancel", ['reason' => 'Dispute'])
            ->assertOk()->assertJsonPath('data.status', 'cancelled');
    }
}
