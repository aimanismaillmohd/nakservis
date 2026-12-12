<?php

namespace Tests\Feature\Booking;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Payment;
use App\Models\Payout;
use App\Models\Service;
use App\Models\SupplierProfile;
use App\Models\User;
use App\Services\Payments\TestGateway;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

/** In-app payment by FPX or Touch 'n Go, refunds and supplier payouts (ADR 0007). */
class PaymentTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $supplierUser;

    private SupplierProfile $supplier;

    private string $bookingId;

    private string $quotationId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-10 10:00', 'Asia/Kuala_Lumpur')); // Thursday

        $this->customer = User::factory()->customer()->create();
        $this->customer->customerProfile()->create(['full_name' => 'Siti Aminah']);
        $service = Service::factory()->create();
        $area = Area::factory()->create();
        $this->supplierUser = User::factory()->supplier()->create();
        $this->supplier = $this->supplierUser->supplierProfile()->create(['business_name' => 'Ahmad Cool', 'contact_name' => 'Ahmad']);
        $this->supplier->forceFill([
            'verification_status' => VerificationStatus::Approved, 'verified_at' => now()->subDay(),
            'bank_name' => 'Test Bank', 'bank_account_holder' => 'Ahmad Cool', 'bank_account_number' => '1122334455',
        ])->save();
        $this->supplier->services()->attach($service);
        $this->supplier->areas()->attach($area);
        $this->supplier->availabilities()->create(['day_of_week' => 6, 'start_time' => '09:00', 'end_time' => '18:00']);

        $this->bookingId = $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $service->id, 'area_id' => $area->id, 'address' => 'No. 12', 'preferred_date' => '2026-12-12',
        ])->json('data.id');
        $inv = $this->supplier->invitations()->firstOrFail();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/invitations/{$inv->id}/accept", ['visit_time' => '10:00']);
        $this->quotationId = $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/quotations", [
            'items' => [['description' => 'Chemical wash', 'quantity' => 2, 'unit_price_sen' => 15000]],
        ])->json('data.quotations.0.id');
    }

    private function startPayment(string $method = 'fpx')
    {
        return $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$this->bookingId}/quotations/{$this->quotationId}/pay", ['method' => $method]);
    }

    private function notify(string $paymentId, string $outcome, string $ref = '')
    {
        return $this->postJson('/api/v1/payments/callback/test', [
            'payment_id' => $paymentId, 'outcome' => $outcome, 'reference' => $ref ?: null,
            'signature' => TestGateway::sign($paymentId, $outcome, $ref),
        ]);
    }

    public function test_only_fpx_and_touch_n_go_are_accepted(): void
    {
        $this->startPayment('cash')->assertJsonValidationErrors('method');
        $this->startPayment('card')->assertJsonValidationErrors('method');
        $this->startPayment('tng')->assertCreated()->assertJsonPath('data.amount_sen', 30000)->assertJsonPath('data.method', 'tng');
    }

    public function test_test_checkout_page_pays_and_approves_the_quotation(): void
    {
        $url = $this->startPayment('fpx')->json('data.checkout_url');
        $path = parse_url($url, PHP_URL_PATH).'?'.parse_url($url, PHP_URL_QUERY);

        $this->get($path)->assertOk()->assertSee('Test payment')->assertSee('RM 300.00')->assertSee('FPX online banking');
        $this->get(parse_url($url, PHP_URL_PATH))->assertForbidden(); // unsigned link

        $this->withoutMiddleware(ValidateCsrfToken::class)
            ->post($path, ['outcome' => 'paid'])->assertOk()->assertSee('Payment successful');

        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")
            ->assertJsonPath('data.payment.status', 'paid')
            ->assertJsonPath('data.quotations.0.status', 'approved');
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")->assertOk();
    }

    public function test_callbacks_are_signed_and_idempotent_and_a_failed_payment_can_be_retried(): void
    {
        $first = $this->startPayment()->json('data.payment_id');
        $this->postJson('/api/v1/payments/callback/test', ['payment_id' => $first, 'outcome' => 'paid', 'signature' => 'forged'])->assertStatus(400);
        $this->postJson('/api/v1/payments/callback/other', [])->assertNotFound();

        $this->notify($first, 'failed')->assertOk();
        $this->assertSame('failed', Payment::find($first)->status->value);
        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")
            ->assertJsonPath('data.quotations.0.status', 'pending')->assertJsonPath('data.payment.status', 'failed');

        $second = $this->startPayment('tng')->json('data.payment_id');
        $this->notify($second, 'paid', 'TNG-1')->assertOk();
        $this->notify($second, 'paid', 'TNG-1')->assertOk(); // repeated notification changes nothing
        $this->assertSame(1, AuditLog::where('action', 'payment.paid')->count());
        $this->assertSame('paid', Payment::find($second)->status->value);
    }

    public function test_a_new_attempt_replaces_an_unfinished_one_and_old_ones_expire(): void
    {
        $first = $this->startPayment()->json('data.payment_id');
        $second = $this->startPayment('tng')->json('data.payment_id');
        $this->assertSame('failed', Payment::find($first)->status->value);

        // While paying, the supplier cannot change the quotation and the customer cannot decline it.
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/quotations", [
            'items' => [['description' => 'x', 'quantity' => 1, 'unit_price_sen' => 100]],
        ])->assertConflict();
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$this->bookingId}/quotations/{$this->quotationId}/decline")->assertConflict();

        $this->travel(31)->minutes();
        $this->artisan('payments:expire-stale')->assertSuccessful();
        $this->assertSame('failed', Payment::find($second)->status->value);
    }

    public function test_money_for_a_changed_quotation_becomes_a_refund(): void
    {
        $paymentId = $this->startPayment()->json('data.payment_id');
        $this->travel(31)->minutes(); // the checkout looks abandoned, so the supplier revises
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/quotations", [
            'items' => [['description' => 'Cheaper', 'quantity' => 1, 'unit_price_sen' => 20000]],
        ])->assertOk();

        $this->notify($paymentId, 'paid', 'LATE-1')->assertOk(); // the bank confirms late
        $this->assertSame('refund_due', Payment::find($paymentId)->status->value);
        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")
            ->assertJsonPath('data.quotations.0.status', 'pending');
    }

    public function test_paid_booking_cannot_be_cancelled_by_customer_and_admin_cancel_creates_a_refund(): void
    {
        $paymentId = $this->startPayment()->json('data.payment_id');
        $this->notify($paymentId, 'paid', 'FPX-1');

        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$this->bookingId}/cancel")
            ->assertConflict()->assertJsonPath('message', fn ($m) => str_contains($m, 'refund'));

        $admin = User::factory()->admin()->create();
        $this->actingAs($admin)->postJson("/api/v1/admin/bookings/{$this->bookingId}/cancel", ['reason' => 'Supplier unavailable'])->assertOk();
        $this->actingAs($admin)->getJson('/api/v1/admin/payments')->assertJsonCount(1, 'data')->assertJsonPath('data.0.status', 'refund_due');

        $this->actingAs($admin)->postJson("/api/v1/admin/payments/{$paymentId}/refunded", [])->assertJsonValidationErrors('reference');
        $this->actingAs($admin)->postJson("/api/v1/admin/payments/{$paymentId}/refunded", ['reference' => 'RF-778'])
            ->assertOk()->assertJsonPath('data.status', 'refunded');
        $this->actingAs($admin)->postJson("/api/v1/admin/payments/{$paymentId}/refunded", ['reference' => 'RF-778'])->assertConflict();
    }

    public function test_completed_job_creates_a_payout_with_commission_that_admin_marks_paid(): void
    {
        config(['payments.commission_percent' => 10]);
        $this->notify($this->startPayment()->json('data.payment_id'), 'paid', 'FPX-2');
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")->assertOk();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/complete")
            ->assertOk()
            ->assertJsonPath('data.final_amount_sen', 30000)
            ->assertJsonPath('data.payout.net_sen', 27000)
            ->assertJsonPath('data.payout.commission_sen', 3000)
            ->assertJsonPath('data.payout.due_by', '2026-12-15') // 3 working days after Thursday
            ->assertJsonPath('data.payout.status', 'due');

        // The customer does not see the supplier's payout.
        $this->actingAs($this->customer)->getJson("/api/v1/customer/bookings/{$this->bookingId}")->assertJsonMissingPath('data.payout');

        $admin = User::factory()->admin()->create();
        $payoutId = $this->actingAs($admin)->getJson('/api/v1/admin/payouts')
            ->assertJsonPath('data.0.supplier.bank_account_number', '1122334455')->json('data.0.id');
        $this->actingAs($admin)->postJson("/api/v1/admin/payouts/{$payoutId}/paid", ['reference' => 'IBG-1'])->assertOk()->assertJsonPath('data.status', 'paid');
        $this->actingAs($admin)->postJson("/api/v1/admin/payouts/{$payoutId}/paid", ['reference' => 'IBG-1'])->assertConflict();
        $this->assertSame('paid', Payout::find($payoutId)->status);
        $this->actingAs($this->supplierUser)->getJson("/api/v1/supplier/jobs/{$this->bookingId}")->assertJsonPath('data.payout.status', 'paid');
    }

    public function test_bank_account_is_validated_masked_and_encrypted(): void
    {
        $this->actingAs($this->supplierUser)->putJson('/api/v1/supplier/bank-account', [
            'bank_name' => 'Test Bank', 'account_holder' => 'Ahmad', 'account_number' => '1234-5678',
        ])->assertJsonValidationErrors('account_number');
        $this->actingAs($this->supplierUser)->putJson('/api/v1/supplier/bank-account', [
            'bank_name' => 'Test Bank', 'account_holder' => 'Ahmad', 'account_number' => '9988776655',
        ])->assertOk()->assertJsonPath('data.account_number_last4', '6655')->assertJsonMissingPath('data.account_number');

        $this->actingAs($this->supplierUser)->getJson('/api/v1/supplier/profile')
            ->assertJsonPath('data.bank_account.account_number_last4', '6655');
        $raw = DB::table('supplier_profiles')->where('id', $this->supplier->id)->value('bank_account_number');
        $this->assertStringNotContainsString('9988776655', $raw);
    }

    public function test_supplier_receives_75_percent_by_default(): void
    {
        $this->assertSame(25.0, config('payments.commission_percent'));
        $this->notify($this->startPayment()->json('data.payment_id'), 'paid', 'FPX-75');
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/start")->assertOk();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/jobs/{$this->bookingId}/complete")
            ->assertOk()
            ->assertJsonPath('data.payout.gross_sen', 30000)
            ->assertJsonPath('data.payout.commission_sen', 7500)
            ->assertJsonPath('data.payout.net_sen', 22500);
    }
}
