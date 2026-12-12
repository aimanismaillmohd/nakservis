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
 * The in-app messages each event sends (ADR 0009), in each recipient's language (ADR 0010). Called inside the same database transaction as the change,
 * so a notice exists only if the change was saved.
 */
class Notices
{
    // ---- To the supplier ----

    public static function invitation(BookingInvitation $invitation): void
    {
        $booking = $invitation->booking;
        $minutes = (int) ceil(now()->diffInMinutes($invitation->expires_at));
        self::send($invitation->supplier?->user, 'invitation', fn (string $l) => [
            __('New job invitation', [], $l),
            __(':service in :area on :day. Reply within :duration or it goes to another supplier.', [
                'service' => $booking->service->name, 'area' => $booking->area->name,
                'day' => self::day($booking, $l), 'duration' => self::duration($minutes, $l),
            ], $l),
        ], $booking);
    }

    public static function paid(Booking $booking, Payment $payment): void
    {
        self::send(self::supplierUser($booking), 'paid', fn (string $l) => [
            __('Customer paid :amount', ['amount' => self::rm($payment->amount_sen)], $l),
            __(':reference: the customer has paid in the app. You can start the job on :day.', [
                'reference' => $booking->reference, 'day' => self::day($booking, $l),
            ], $l),
        ], $booking);
    }

    public static function payoutPaid(Payout $payout): void
    {
        $booking = $payout->booking;
        self::send(self::supplierUser($booking), 'payout_paid', fn (string $l) => [
            __('Payout sent: :amount', ['amount' => self::rm($payout->net_sen)], $l),
            __('For :reference, transferred to your bank account (reference :payout).', [
                'reference' => $booking->reference, 'payout' => $payout->reference,
            ], $l),
        ], $booking);
    }

    public static function reviewed(Booking $booking, Review $review): void
    {
        self::send(self::supplierUser($booking), 'reviewed', fn (string $l) => [
            __($review->rating === 1 ? 'New review: 1 star' : 'New review: :rating stars', ['rating' => $review->rating], $l),
            $review->comment ? "“{$review->comment}”" : __('The customer rated :reference.', ['reference' => $booking->reference], $l),
        ], $booking);
    }

    public static function verification(SupplierProfile $supplier): void
    {
        $approved = $supplier->verification_status->value === 'approved';
        self::send($supplier->user, $approved ? 'verified' : 'not_verified', fn (string $l) => $approved
            ? [__('Your business is verified', [], $l), __('You will now receive job invitations in the areas you cover.', [], $l)]
            : [__('Your profile was not approved', [], $l), $supplier->rejection_reason ?: __('Please check your details and submit again.', [], $l)]);
    }

    // ---- To the customer ----

    public static function accepted(Booking $booking): void
    {
        self::send($booking->customer, 'accepted', fn (string $l) => [
            __(':name took your booking', ['name' => $booking->supplier?->business_name ?? __('A supplier', [], $l)], $l),
            __('Visit on :day at :time. They will send you a quotation.', [
                'day' => self::day($booking, $l), 'time' => substr((string) $booking->visit_time, 0, 5),
            ], $l),
        ], $booking);
    }

    public static function noSupplier(Booking $booking): void
    {
        self::send($booking->customer, 'no_supplier', fn (string $l) => [
            __('No supplier available', [], $l),
            __('Sorry, no supplier could take :reference for :day. Please try another date.', [
                'reference' => $booking->reference, 'day' => self::day($booking, $l),
            ], $l),
        ], $booking);
    }

    public static function quotation(Booking $booking, Quotation $quotation): void
    {
        self::send($booking->customer, 'quotation', fn (string $l) => [
            __('Quotation received: :amount', ['amount' => self::rm($quotation->total_sen)], $l),
            __("For :reference. Pay in the app by FPX or Touch 'n Go to confirm the job.", ['reference' => $booking->reference], $l),
        ], $booking);
    }

    public static function started(Booking $booking): void
    {
        self::send($booking->customer, 'started', fn (string $l) => [
            __('Work has started', [], $l),
            __('Your supplier has started :reference.', ['reference' => $booking->reference], $l),
        ], $booking);
    }

    public static function completed(Booking $booking): void
    {
        self::send($booking->customer, 'completed', fn (string $l) => [
            __('Job done', [], $l),
            __(':reference is complete. Please rate :name.', [
                'reference' => $booking->reference,
                'name' => $booking->supplier?->business_name ?? __('your supplier', [], $l),
            ], $l),
        ], $booking);
    }

    public static function refunded(Payment $payment): void
    {
        $booking = $payment->booking;
        self::send($booking->customer, 'refunded', fn (string $l) => [
            __('Refund made: :amount', ['amount' => self::rm($payment->amount_sen)], $l),
            __('For :reference (reference :refund). It may take a few days to reach your account.', [
                'reference' => $booking->reference, 'refund' => $payment->refund_reference,
            ], $l),
        ], $booking);
    }

    // ---- To both ----

    /** Tells everyone involved except whoever cancelled. */
    public static function cancelled(Booking $booking, string $by): void
    {
        $reason = fn (string $l) => $booking->cancel_reason ? ' '.__('Reason: :reason', ['reason' => $booking->cancel_reason], $l) : '';
        if ($by !== 'customer') {
            self::send($booking->customer, 'cancelled', fn (string $l) => [
                __('Booking cancelled', [], $l),
                __(':reference was cancelled by NAKservis!.', ['reference' => $booking->reference], $l).$reason($l),
            ], $booking);
        }
        if ($by !== 'supplier' && $booking->supplier_profile_id) {
            self::send(self::supplierUser($booking), 'cancelled', fn (string $l) => [
                __('Booking cancelled', [], $l),
                $by === 'customer'
                    ? __(':reference on :day was cancelled by the customer.', ['reference' => $booking->reference, 'day' => self::day($booking, $l)], $l)
                    : __(':reference on :day was cancelled by NAKservis!.', ['reference' => $booking->reference, 'day' => self::day($booking, $l)], $l).$reason($l),
            ], $booking);
        }
    }

    // ----

    /**
     * Stores the notice in the language the recipient chose in their app (ADR 0010).
     *
     * @param  callable(string): array{0: string, 1: string}  $text  the title and body in a given language
     */
    private static function send(?User $user, string $kind, callable $text, ?Booking $booking = null): void
    {
        if (! $user) {
            return;
        }
        [$title, $body] = $text(self::language($user));
        $user->notify(new AppNotice($kind, $title, $body, $booking?->id));
    }

    /** `ms` (the default) or `en`, from the recipient's customer or supplier profile. */
    private static function language(User $user): string
    {
        $language = $user->customerProfile?->preferred_language ?? $user->supplierProfile?->preferred_language;

        return $language === 'en' ? 'en' : 'ms';
    }

    private static function supplierUser(Booking $booking): ?User
    {
        return $booking->supplier?->user;
    }

    private static function day(Booking $booking, string $language): string
    {
        return $booking->preferred_date->copy()->locale($language)->translatedFormat('D j M');
    }

    private static function rm(int $sen): string
    {
        return 'RM '.number_format($sen / 100, 2);
    }

    private static function duration(int $minutes, string $language): string
    {
        if ($minutes >= 60 && $minutes % 60 === 0) {
            return __($minutes === 60 ? '1 hour' : ':hours hours', ['hours' => $minutes / 60], $language);
        }

        return $minutes >= 60
            ? __(':hours h :minutes min', ['hours' => intdiv($minutes, 60), 'minutes' => $minutes % 60], $language)
            : __(':minutes min', ['minutes' => $minutes], $language);
    }
}
