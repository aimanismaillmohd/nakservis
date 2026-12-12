<?php

namespace App\Services\Jobs;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Enums\QuotationStatus;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\Quotation;
use App\Models\Review;
use App\Models\User;
use App\Services\Booking\BookingConflict;
use App\Services\Notices;
use App\Services\Payments\PaymentService;
use Closure;
use Illuminate\Support\Facades\DB;

/**
 * What happens after a supplier accepts (ADR 0006, 0007): quotation → customer pays in the app (which approves it)
 * or declines → job starts →
 * job completed → customer reviews. Every step locks the booking so two taps cannot both succeed.
 */
class JobFlow
{
    /**
     * @param  list<array{description: string, quantity: int, unit_price_sen: int}>  $items
     */
    public function sendQuotation(Booking $booking, array $items, ?string $note, User $actor): Quotation
    {
        return $this->locked($booking, function (Booking $booking) use ($items, $note, $actor) {
            if ($booking->status !== BookingStatus::Accepted) {
                throw new BookingConflict('Quotations can only be sent after you accept and before the job starts.');
            }
            if ($booking->quotations()->where('status', QuotationStatus::Approved)->exists()) {
                throw new BookingConflict('The customer already approved a quotation for this job.');
            }
            if ($booking->payments()->where('status', PaymentStatus::Pending)
                ->where('created_at', '>=', now()->subMinutes(config('payments.pending_minutes')))->exists()) {
                throw new BookingConflict('The customer is paying for your quotation right now. Please wait a few minutes.');
            }
            if ($booking->quotations()->count() >= config('booking.max_quotations')) {
                throw new BookingConflict('You have sent the most quotations allowed for this job. Please call the customer.');
            }

            $lines = array_map(fn (array $i) => [
                'description' => $i['description'],
                'quantity' => (int) $i['quantity'],
                'unit_price_sen' => (int) $i['unit_price_sen'],
                'amount_sen' => (int) $i['quantity'] * (int) $i['unit_price_sen'],
            ], $items);
            $total = array_sum(array_column($lines, 'amount_sen'));
            if ($total > config('booking.max_quotation_total_sen')) {
                throw new BookingConflict('The total is too high for an in-app quotation.', 422, 'items');
            }

            $booking->quotations()->where('status', QuotationStatus::Pending)
                ->update(['status' => QuotationStatus::Replaced->value, 'updated_at' => now()]);
            $quotation = $booking->quotations()->create([
                'supplier_profile_id' => $booking->supplier_profile_id,
                'items' => $lines,
                'total_sen' => $total,
                'note' => $note,
            ]);
            AuditLog::record($actor, 'quotation.sent', $booking, ['quotation_id' => $quotation->id, 'total_sen' => $total]);
            Notices::quotation($booking, $quotation);

            return $quotation;
        });
    }

    public function decline(Booking $booking, Quotation $quotation, ?string $reason, User $actor): Booking
    {
        return $this->answer($booking, $quotation, $actor, QuotationStatus::Declined, $reason);
    }

    public function start(Booking $booking, User $actor): Booking
    {
        return $this->locked($booking, function (Booking $booking) use ($actor) {
            if ($booking->status !== BookingStatus::Accepted) {
                throw new BookingConflict('This job cannot be started now.');
            }
            if (! $booking->quotations()->where('status', QuotationStatus::Approved)->exists()) {
                throw new BookingConflict('Wait for the customer to pay for your quotation before starting.');
            }
            $booking->forceFill(['status' => BookingStatus::InProgress, 'started_at' => now()])->save();
            AuditLog::record($actor, 'booking.started', $booking, []);
            Notices::started($booking);

            return $booking;
        });
    }

    public function complete(Booking $booking, User $actor): Booking
    {
        return $this->locked($booking, function (Booking $booking) use ($actor) {
            if ($booking->status !== BookingStatus::InProgress) {
                throw new BookingConflict('Only a job in progress can be marked as done.');
            }
            $amount = $booking->payments()->where('status', PaymentStatus::Paid)->value('amount_sen');
            if ($amount === null) {
                throw new BookingConflict('This job has no payment on record. Please contact NAKservis! support.');
            }
            $booking->forceFill([
                'status' => BookingStatus::Completed,
                'completed_at' => now(),
                'final_amount_sen' => $amount,
            ])->save();
            PaymentService::createPayout($booking, $amount);
            AuditLog::record($actor, 'booking.completed', $booking, ['final_amount_sen' => $amount]);
            Notices::completed($booking);

            return $booking;
        });
    }

    public function review(Booking $booking, int $rating, ?string $comment, User $actor): Review
    {
        return $this->locked($booking, function (Booking $booking) use ($rating, $comment, $actor) {
            if ($booking->status !== BookingStatus::Completed) {
                throw new BookingConflict('You can rate the supplier once the job is done.');
            }
            if ($booking->review()->exists()) {
                throw new BookingConflict('You have already rated this job.');
            }
            $review = $booking->review()->create([
                'customer_id' => $booking->customer_id,
                'supplier_profile_id' => $booking->supplier_profile_id,
                'rating' => $rating,
                'comment' => $comment,
            ]);
            AuditLog::record($actor, 'review.created', $booking, ['rating' => $rating]);
            Notices::reviewed($booking, $review);

            return $review;
        });
    }

    /** Declining only; approval happens when the customer pays (PaymentService::settle). */
    private function answer(Booking $booking, Quotation $quotation, User $actor, QuotationStatus $to, ?string $reason): Booking
    {
        return $this->locked($booking, function (Booking $booking) use ($quotation, $actor, $to, $reason) {
            $quotation = Quotation::whereKey($quotation->id)->lockForUpdate()->firstOrFail();
            if ($quotation->status !== QuotationStatus::Pending || $booking->status !== BookingStatus::Accepted) {
                throw new BookingConflict('This quotation is no longer waiting for your answer.');
            }
            if ($booking->payments()->where('quotation_id', $quotation->id)->where('status', PaymentStatus::Pending)
                ->where('created_at', '>=', now()->subMinutes(config('payments.pending_minutes')))->exists()) {
                throw new BookingConflict('A payment for this quotation is in progress. Finish or cancel it first.');
            }
            $quotation->forceFill(['status' => $to, 'responded_at' => now(), 'decline_reason' => $reason])->save();
            AuditLog::record($actor, 'quotation.'.$to->value, $booking, array_filter([
                'quotation_id' => $quotation->id, 'total_sen' => $quotation->total_sen, 'reason' => $reason,
            ]));

            return $booking;
        });
    }

    /**
     * @template T
     *
     * @param  Closure(Booking): T  $fn
     * @return T
     */
    private function locked(Booking $booking, Closure $fn): mixed
    {
        return DB::transaction(fn () => $fn(Booking::whereKey($booking->id)->lockForUpdate()->firstOrFail()));
    }
}
