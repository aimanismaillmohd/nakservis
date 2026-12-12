<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Services\Booking\BookingMatcher;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class BookingController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'supplier.user', 'customer.customerProfile', 'quotations', 'review', 'payments', 'payout'];

    public function __construct(private readonly BookingMatcher $matcher) {}

    /** GET /api/v1/admin/bookings?status=&q= — newest first; q matches reference. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', Rule::enum(BookingStatus::class)],
            'q' => ['nullable', 'string', 'max:20'],
        ]);
        $this->matcher->expireDue();

        $bookings = Booking::with(self::RELATIONS)
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))
            ->when($request->query('q'), fn ($q, $term) => $q->where('reference', 'ilike', '%'.addcslashes($term, '%_\\').'%'))
            ->latest()
            ->paginate(25);

        return BookingResource::collection($bookings);
    }

    /** GET /api/v1/admin/bookings/{booking} — with every invitation sent. */
    public function show(Booking $booking): BookingResource
    {
        $this->matcher->expireDue();

        return BookingResource::make($booking->fresh()->load([...self::RELATIONS, 'invitations.supplier']));
    }

    /** POST /api/v1/admin/bookings/{booking}/cancel — `{reason}` required; the customer sees it. */
    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:500']]);
        $booking = $this->matcher->cancel($booking, 'admin', $data['reason'], $request->user());

        return BookingResource::make($booking->load([...self::RELATIONS, 'invitations.supplier']));
    }
}
