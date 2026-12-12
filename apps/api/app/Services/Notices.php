<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\BookingInvitation;
use App\Models\Payment;
use App\Models\Payout;
use App\Models\Quotation;
use App\Models\Review;
use App\Models\SupplierProfile;
use App\Models\User;
use App\Notifications\AppNotice;

/**
 * The in-app messages each event sends (ADR 0008). Called inside the same database transaction as the change,
 * so a notice exists only if the change was saved.
 */
class Notices
{
    // ---- To the supplier ----

    public static function invitation(BookingInvitation $invitation): void
    {
        $booking = $invitation->booking;
        $minutes = (int) ceil(now()->diffInMinutes($invitation->expires_at));
        self::send($invitation->supplier?->user, 'invitation', 'New job invitation',
            "{$booking->service->name} in {$booking->area->name} on ".self::day($booking).'. '
            .'Reply within '.self::duration($minutes).' or it goes to another supplier.', $booking);
    }

    public static function paid(Booking $booking, Payment $payment): void
    {
        self::send(self::supplierUser($booking), 'paid', 'Customer paid '.self::rm($payment->amount_sen),
            "{$booking->reference}: the customer has paid in the app. You can start the job on ".self::day($booking).'.', $booking);
    }

    public static function payoutPaid(Payout $payout): void
    {
        $booking = $payout->booking;
        self::send(self::supplierUser($booking), 'payout_paid', 'Payout sent: '.self::rm($payout->net_sen),
            "For {$booking->reference}, transferred to your bank account (reference {$payout->reference}).", $booking);
    }

    public static function reviewed(Booking $booking, Review $review): void
    {
        self::send(self::supplierUser($booking), 'reviewed', "New review: {$review->rating} ".($review->rating === 1 ? 'star' : 'stars'),
            $review->comment ? "“{$review->comment}”" : "The customer rated {$booking->reference}.", $booking);
    }

    public static function verification(SupplierProfile $supplier): void
    {
        $approved = $supplier->verification_status->value === 'approved';
        self::send($supplier->user, $approved ? 'verified' : 'not_verified',
            $approved ? 'Your business is verified' : 'Your profile was not approved',
            $approved
                ? 'You will now receive job invitations in the areas you cover.'
                : ($supplier->rejection_reason ?: 'Please check your details and submit again.'));
    }

    // ---- To the customer ----

    public static function accepted(Booking $booking): void
    {
        $name = $booking->supplier?->business_name ?? 'A supplier';
        self::send($booking->customer, 'accepted', "{$name} took your booking",
            'Visit on '.self::day($booking).' at '.substr((string) $booking->visit_time, 0, 5).'. They will send you a quotation.', $booking);
    }

    public static function noSupplier(Booking $booking): void
    {
        self::send($booking->customer, 'no_supplier', 'No supplier available',
            "Sorry, no supplier could take {$booking->reference} for ".self::day($booking).'. Please try another date.', $booking);
    }

    public static function quotation(Booking $booking, Quotation $quotation): void
    {
        self::send($booking->customer, 'quotation', 'Quotation received: '.self::rm($quotation->total_sen),
            "For {$booking->reference}. Pay in the app by FPX or Touch 'n Go to confirm the job.", $booking);
    }

    public static function started(Booking $booking): void
    {
        self::send($booking->customer, 'started', 'Work has started', "Your supplier has started {$booking->reference}.", $booking);
    }

    public static function completed(Booking $booking): void
    {
        $name = $booking->supplier?->business_name ?? 'your supplier';
        self::send($booking->customer, 'completed', 'Job done', "{$booking->reference} is complete. Please rate {$name}.", $booking);
    }

    public static function refunded(Payment $payment): void
    {
        $booking = $payment->booking;
        self::send($booking->customer, 'refunded', 'Refund made: '.self::rm($payment->amount_sen),
            "For {$booking->reference} (reference {$payment->refund_reference}). It may take a few days to reach your account.", $booking);
    }

    // ---- To both ----

    /** Tells everyone involved except whoever cancelled. */
    public static function cancelled(Booking $booking, string $by): void
    {
        $reason = $booking->cancel_reason ? " Reason: {$booking->cancel_reason}" : '';
        if ($by !== 'customer') {
            self::send($booking->customer, 'cancelled', 'Booking cancelled',
                "{$booking->reference} was cancelled by NAKservis!.{$reason}", $booking);
        }
        if ($by !== 'supplier' && $booking->supplier_profile_id) {
            self::send(self::supplierUser($booking), 'cancelled', 'Booking cancelled',
                "{$booking->reference} on ".self::day($booking).' was cancelled'.($by === 'customer' ? ' by the customer.' : " by NAKservis!.{$reason}"), $booking);
        }
    }

    // ----

    private static function send(?User $user, string $kind, string $title, string $body, ?Booking $booking = null): void
    {
        $user?->notify(new AppNotice($kind, $title, $body, $booking?->id));
    }

    private static function supplierUser(Booking $booking): ?User
    {
        return $booking->supplier?->user;
    }

    private static function day(Booking $booking): string
    {
        return $booking->preferred_date->format('D j M');
    }

    private static function rm(int $sen): string
    {
        return 'RM '.number_format($sen / 100, 2);
    }

    private static function duration(int $minutes): string
    {
        return $minutes >= 60 && $minutes % 60 === 0
            ? ($minutes / 60).' '.($minutes === 60 ? 'hour' : 'hours')
            : ($minutes >= 60 ? intdiv($minutes, 60).' h '.($minutes % 60).' min' : "{$minutes} min");
    }
}
