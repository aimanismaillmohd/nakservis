<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Enums\InvitationStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Http\Resources\InvitationResource;
use App\Models\BookingInvitation;
use App\Services\Booking\BookingMatcher;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class InvitationController extends Controller
{
    public function __construct(private readonly BookingMatcher $matcher) {}

    /** GET /api/v1/supplier/invitations — open invitations, soonest to expire first. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $this->matcher->expireDue();
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);

        return InvitationResource::collection(
            $profile->invitations()->where('status', InvitationStatus::Pending)
                ->with('booking.service.category', 'booking.area')
                ->orderBy('expires_at')->get(),
        );
    }

    /** GET /api/v1/supplier/invitations/{invitation} */
    public function show(Request $request, BookingInvitation $invitation): InvitationResource
    {
        $this->authorizeOwner($request, $invitation);
        $this->matcher->expireDue();

        return InvitationResource::make($invitation->fresh()->load('booking.service.category', 'booking.area'));
    }

    /** POST /api/v1/supplier/invitations/{invitation}/accept — `{visit_time: "HH:MM"}` within working hours that day. */
    public function accept(Request $request, BookingInvitation $invitation): BookingResource
    {
        $this->authorizeOwner($request, $invitation);
        $data = $request->validate(['visit_time' => ['required', 'date_format:H:i']]);

        $booking = $this->matcher->accept($invitation, $data['visit_time'], $request->user());

        return BookingResource::make($booking->load('service.category', 'area', 'customer.customerProfile', 'supplier.user'));
    }

    /** POST /api/v1/supplier/invitations/{invitation}/decline */
    public function decline(Request $request, BookingInvitation $invitation): InvitationResource
    {
        $this->authorizeOwner($request, $invitation);
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:500']]);

        $this->matcher->decline($invitation, $data['reason'] ?? null);

        return InvitationResource::make($invitation->fresh()->load('booking.service.category', 'booking.area'));
    }

    private function authorizeOwner(Request $request, BookingInvitation $invitation): void
    {
        abort_unless($invitation->supplier_profile_id === $request->user()->supplierProfile?->id, 404);
    }
}
