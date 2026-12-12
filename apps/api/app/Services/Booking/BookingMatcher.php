<?php

namespace App\Services\Booking;

use App\Enums\BookingStatus;
use App\Enums\InvitationStatus;
use App\Enums\PaymentStatus;
use App\Enums\QuotationStatus;
use App\Enums\UserStatus;
use App\Enums\VerificationStatus;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\BookingInvitation;
use App\Models\SupplierProfile;
use App\Models\User;
use App\Services\Notices;
use App\Services\Payments\PaymentService;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Finds a supplier for a booking, one at a time (ADR 0004).
 *
 * A supplier matches when they are approved and active, offer the service, cover the area,
 * have working hours on the booking's weekday, and have not been invited to this booking before.
 * Least-recently-busy suppliers go first so invitations are spread fairly.
 */
class BookingMatcher
{
    /** Invite the next matching supplier, or mark the booking no_supplier. Call inside a transaction holding the booking lock. */
    public function inviteNext(Booking $booking): ?BookingInvitation
    {
        if ($booking->status !== BookingStatus::Matching) {
            return null;
        }

        $now = now();
        $dayStart = $booking->preferredDayStart();
        $tried = $booking->invitations()->count();

        $supplier = ($tried < config('booking.max_invitations') && $now->lt($dayStart))
            ? $this->candidates($booking)->first()
            : null;

        if (! $supplier) {
            $booking->forceFill(['status' => BookingStatus::NoSupplier])->save();
            AuditLog::record(null, 'booking.no_supplier', $booking, ['invited' => $tried]);
            Notices::noSupplier($booking);

            return null;
        }

        // Two hours, but never past the start of the preferred day.
        $expiresAt = $now->copy()->addMinutes(config('booking.invitation_minutes'));
        if ($expiresAt->gt($dayStart)) {
            $expiresAt = $dayStart->copy()->utc();
        }

        $invitation = $booking->invitations()->create([
            'supplier_profile_id' => $supplier->id,
            'status' => InvitationStatus::Pending,
            'expires_at' => $expiresAt,
        ]);
        Notices::invitation($invitation);

        return $invitation;
    }

    /** Suppliers who could take this booking, best first. */
    public function candidates(Booking $booking)
    {
        $dayOfWeek = $booking->preferredDayStart()->dayOfWeek; // 0 = Sunday, like supplier_availabilities

        return SupplierProfile::query()
            ->where('verification_status', VerificationStatus::Approved)
            ->whereHas('user', fn ($q) => $q->where('status', UserStatus::Active))
            ->whereHas('services', fn ($q) => $q->whereKey($booking->service_id))
            ->whereHas('areas', fn ($q) => $q->whereKey($booking->area_id))
            ->whereHas('availabilities', fn ($q) => $q->where('day_of_week', $dayOfWeek))
            ->whereDoesntHave('invitations', fn ($q) => $q->where('booking_id', $booking->id))
            ->withCount(['invitations as recent_invitations' => fn ($q) => $q->where('created_at', '>=', now()->subDays(30))])
            ->orderBy('recent_invitations')
            ->orderBy('verified_at')
            ->orderBy('id');
    }

    /** Close invitations whose time is up and move each booking on. Safe to call often. */
    public function expireDue(): int
    {
        $due = BookingInvitation::where('status', InvitationStatus::Pending)
            ->where('expires_at', '<=', now())
            ->pluck('booking_id');

        foreach ($due as $bookingId) {
            DB::transaction(function () use ($bookingId) {
                $booking = Booking::whereKey($bookingId)->lockForUpdate()->first();
                $invitation = $booking?->invitations()
                    ->where('status', InvitationStatus::Pending)
                    ->where('expires_at', '<=', now())
                    ->first();
                if (! $invitation) {
                    return; // Someone else handled it.
                }
                $invitation->forceFill(['status' => InvitationStatus::Expired])->save();
                $this->inviteNext($booking);
            });
        }

        return $due->count();
    }

    /**
     * The supplier accepts and proposes a visit time on the preferred date.
     *
     * @throws BookingConflict
     */
    public function accept(BookingInvitation $invitation, string $visitTime, User $actor): Booking
    {
        $this->expireDue();

        return DB::transaction(function () use ($invitation, $visitTime, $actor) {
            $booking = Booking::whereKey($invitation->booking_id)->lockForUpdate()->first();
            $invitation = $invitation->fresh();

            $this->assertOpen($booking, $invitation);

            $supplier = $invitation->supplier;
            $dayOfWeek = $booking->preferredDayStart()->dayOfWeek;
            $withinHours = $supplier->availabilities()
                ->where('day_of_week', $dayOfWeek)
                ->where('start_time', '<=', $visitTime)
                ->where('end_time', '>', $visitTime)
                ->exists();
            if (! $withinHours) {
                throw new BookingConflict('Choose a time within your working hours on that day.', 422, 'visit_time');
            }

            $invitation->forceFill(['status' => InvitationStatus::Accepted, 'responded_at' => now()])->save();
            $booking->forceFill([
                'status' => BookingStatus::Accepted,
                'supplier_profile_id' => $supplier->id,
                'visit_time' => $visitTime,
                'accepted_at' => now(),
            ])->save();
            AuditLog::record($actor, 'booking.accepted', $booking, ['supplier_profile_id' => $supplier->id, 'visit_time' => $visitTime]);
            Notices::accepted($booking->setRelation('supplier', $supplier));

            return $booking;
        });
    }

    /** @throws BookingConflict */
    public function decline(BookingInvitation $invitation, ?string $reason): Booking
    {
        $this->expireDue();

        return DB::transaction(function () use ($invitation, $reason) {
            $booking = Booking::whereKey($invitation->booking_id)->lockForUpdate()->first();
            $invitation = $invitation->fresh();

            $this->assertOpen($booking, $invitation);

            $invitation->forceFill([
                'status' => InvitationStatus::Declined,
                'responded_at' => now(),
                'decline_reason' => $reason,
            ])->save();
            $this->inviteNext($booking);

            return $booking->fresh();
        });
    }

    /** @throws BookingConflict */
    public function cancel(Booking $booking, string $by, ?string $reason, User $actor): Booking
    {
        return DB::transaction(function () use ($booking, $by, $reason, $actor) {
            $booking = Booking::whereKey($booking->id)->lockForUpdate()->first();

            if ($by === 'customer' && $booking->payments()->where('status', PaymentStatus::Paid)->exists()) {
                throw new BookingConflict("You have paid for this job, so it can't be cancelled in the app. Please contact NAKservis! support for a refund.");
            }
            if (! $booking->status->canCancel($by)) {
                throw new BookingConflict($by === 'customer' && $booking->status === BookingStatus::InProgress
                    ? 'The job has started, so it can no longer be cancelled in the app. Please contact NAKservis! support.'
                    : 'This booking can no longer be cancelled.');
            }

            $from = $booking->status->value;
            $booking->invitations()->where('status', InvitationStatus::Pending)
                ->update(['status' => InvitationStatus::Withdrawn->value, 'updated_at' => now()]);
            $booking->quotations()->where('status', QuotationStatus::Pending)
                ->update(['status' => QuotationStatus::Withdrawn->value, 'updated_at' => now()]);
            PaymentService::markRefundDue($booking);
            $booking->forceFill([
                'status' => BookingStatus::Cancelled,
                'cancelled_at' => now(),
                'cancelled_by' => $by,
                'cancel_reason' => $reason,
            ])->save();
            AuditLog::record($actor, 'booking.cancelled', $booking, array_filter(['from' => $from, 'by' => $by, 'reason' => $reason]));
            Notices::cancelled($booking, $by);

            return $booking;
        });
    }

    /** Throws unless the invitation can still be answered. Callers run expireDue() first. */
    private function assertOpen(Booking $booking, BookingInvitation $invitation): void
    {
        $expired = $invitation->status === InvitationStatus::Expired
            || ($invitation->status === InvitationStatus::Pending && $invitation->expires_at->lte(now()));
        if ($expired) {
            throw new BookingConflict('This invitation has expired.');
        }
        if ($invitation->status !== InvitationStatus::Pending || $booking->status !== BookingStatus::Matching) {
            throw new BookingConflict('This invitation is no longer open.');
        }
    }

    /** Today in Malaysia. */
    public static function today(): Carbon
    {
        return now(config('booking.timezone'))->startOfDay();
    }
}
