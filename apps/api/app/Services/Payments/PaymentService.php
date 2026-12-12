<?php

namespace App\Services\Payments;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Enums\QuotationStatus;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\Payment;
use App\Models\Payout;
use App\Models\Quotation;
use App\Models\User;
use App\Services\Booking\BookingConflict;
use App\Services\Notices;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * In-app payment (ADR 0007): paying a quotation approves it. NAKservis! holds the money until the job is done,
 * then owes the supplier a payout (minus commission). No cash.
 */
class PaymentService
{
    public function __construct(private readonly PaymentGateway $gateway) {}

    /** Starts paying a pending quotation by `fpx` or `tng`. Returns the payment with its checkout URL. */
    public function start(Booking $booking, Quotation $quotation, string $method, User $customer): Payment
    {
        $this->expireStale();

        $payment = DB::transaction(function () use ($booking, $quotation, $method, $customer) {
            $booking = Booking::whereKey($booking->id)->lockForUpdate()->firstOrFail();
            $quotation = Quotation::whereKey($quotation->id)->lockForUpdate()->firstOrFail();
            if ($booking->status !== BookingStatus::Accepted || $quotation->status !== QuotationStatus::Pending) {
                throw new BookingConflict('This quotation is no longer waiting for payment.');
            }
            // A new attempt replaces one the customer left unfinished.
            $booking->payments()->where('status', PaymentStatus::Pending)->update([
                'status' => PaymentStatus::Failed->value, 'failed_at' => now(),
                'failure_reason' => 'Replaced by a new payment attempt.', 'updated_at' => now(),
            ]);

            return Payment::create([
                'booking_id' => $booking->id,
                'quotation_id' => $quotation->id,
                'customer_id' => $customer->id,
                'amount_sen' => $quotation->total_sen,
                'method' => $method,
                'provider' => $this->gateway->name(),
            ]);
        });

        $payment->forceFill(['checkout_url' => $this->gateway->startCheckout($payment)])->save();
        AuditLog::record($customer, 'payment.started', $booking, ['payment_id' => $payment->id, 'method' => $method, 'amount_sen' => $payment->amount_sen]);

        return $payment;
    }

    /**
     * Applies the provider's answer. Safe to call twice: only a pending payment changes. Money received for a
     * quotation that is no longer payable (cancelled booking, replaced quotation) becomes a refund to make.
     */
    public function settle(GatewayResult $result): Payment
    {
        return DB::transaction(function () use ($result) {
            $payment = Payment::whereKey($result->paymentId)->firstOrFail();
            $booking = Booking::whereKey($payment->booking_id)->lockForUpdate()->firstOrFail();
            $payment = Payment::whereKey($payment->id)->lockForUpdate()->firstOrFail();

            if ($payment->status !== PaymentStatus::Pending && ! ($payment->status === PaymentStatus::Failed && $result->paid)) {
                return $payment; // already settled
            }

            if (! $result->paid) {
                $payment->forceFill([
                    'status' => PaymentStatus::Failed, 'failed_at' => now(),
                    'failure_reason' => $result->failureReason ?? 'The payment was not completed.',
                    'provider_ref' => $result->providerRef ?? $payment->provider_ref,
                ])->save();
                AuditLog::record(null, 'payment.failed', $booking, ['payment_id' => $payment->id]);

                return $payment;
            }

            $quotation = Quotation::whereKey($payment->quotation_id)->lockForUpdate()->firstOrFail();
            $payable = $booking->status === BookingStatus::Accepted
                && $quotation->status === QuotationStatus::Pending
                && ! $booking->payments()->where('status', PaymentStatus::Paid)->exists();

            $payment->forceFill([
                'status' => $payable ? PaymentStatus::Paid : PaymentStatus::RefundDue,
                'paid_at' => now(),
                'provider_ref' => $result->providerRef ?? $payment->provider_ref,
                'failed_at' => null,
                'failure_reason' => $payable ? null : 'Paid after the quotation or booking changed.',
            ])->save();

            if ($payable) {
                $quotation->forceFill(['status' => QuotationStatus::Approved, 'responded_at' => now()])->save();
                AuditLog::record(null, 'payment.paid', $booking, ['payment_id' => $payment->id, 'amount_sen' => $payment->amount_sen, 'method' => $payment->method]);
                AuditLog::record(null, 'quotation.approved', $booking, ['quotation_id' => $quotation->id, 'total_sen' => $quotation->total_sen]);
                Notices::paid($booking, $payment);
            } else {
                AuditLog::record(null, 'payment.refund_due', $booking, ['payment_id' => $payment->id, 'amount_sen' => $payment->amount_sen]);
            }

            return $payment;
        });
    }

    /** Gives up checkouts left unfinished, so the customer can try again and the supplier can revise. */
    public function expireStale(): int
    {
        return Payment::where('status', PaymentStatus::Pending)
            ->where('created_at', '<', now()->subMinutes(config('payments.pending_minutes')))
            ->update([
                'status' => PaymentStatus::Failed->value, 'failed_at' => now(),
                'failure_reason' => 'The payment was not finished in time.', 'updated_at' => now(),
            ]);
    }

    /** Called inside JobFlow::complete's lock: records what NAKservis! owes the supplier. */
    public static function createPayout(Booking $booking, int $grossSen): Payout
    {
        $commission = (int) round($grossSen * config('payments.commission_percent') / 100);

        return Payout::create([
            'booking_id' => $booking->id,
            'supplier_profile_id' => $booking->supplier_profile_id,
            'gross_sen' => $grossSen,
            'commission_sen' => $commission,
            'net_sen' => $grossSen - $commission,
            'due_by' => self::addWorkingDays(now(config('booking.timezone')), config('payments.payout_working_days'))->toDateString(),
        ]);
    }

    /** Called inside BookingMatcher::cancel's lock: money already received must go back. */
    public static function markRefundDue(Booking $booking): void
    {
        $booking->payments()->where('status', PaymentStatus::Paid)->update([
            'status' => PaymentStatus::RefundDue->value, 'updated_at' => now(),
        ]);
    }

    public function markRefunded(Payment $payment, string $reference, User $admin): Payment
    {
        return DB::transaction(function () use ($payment, $reference, $admin) {
            $payment = Payment::whereKey($payment->id)->lockForUpdate()->firstOrFail();
            if ($payment->status !== PaymentStatus::RefundDue) {
                throw new BookingConflict('Only a payment waiting for a refund can be marked as refunded.');
            }
            $payment->forceFill(['status' => PaymentStatus::Refunded, 'refunded_at' => now(), 'refund_reference' => $reference])->save();
            AuditLog::record($admin, 'payment.refunded', $payment->booking, ['payment_id' => $payment->id, 'reference' => $reference]);
            Notices::refunded($payment);

            return $payment;
        });
    }

    public function markPayoutPaid(Payout $payout, string $reference, User $admin): Payout
    {
        return DB::transaction(function () use ($payout, $reference, $admin) {
            $payout = Payout::whereKey($payout->id)->lockForUpdate()->firstOrFail();
            if ($payout->status !== 'due') {
                throw new BookingConflict('This payout is already marked as paid.');
            }
            $payout->forceFill(['status' => 'paid', 'paid_at' => now(), 'reference' => $reference, 'paid_by' => $admin->id])->save();
            AuditLog::record($admin, 'payout.paid', $payout->booking, ['payout_id' => $payout->id, 'net_sen' => $payout->net_sen, 'reference' => $reference]);
            Notices::payoutPaid($payout);

            return $payout;
        });
    }

    private static function addWorkingDays(Carbon $from, int $days): Carbon
    {
        $d = $from->copy();
        while ($days > 0) {
            $d->addDay();
            if (! $d->isWeekend()) {
                $days--;
            }
        }

        return $d;
    }
}
