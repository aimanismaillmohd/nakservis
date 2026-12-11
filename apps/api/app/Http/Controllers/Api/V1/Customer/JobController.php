<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Quotation;
use App\Services\Jobs\JobFlow;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** The customer's side of a job: answer quotations, rate the supplier (ADR 0006). */
class JobController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'supplier.user', 'quotations', 'review'];

    public function __construct(private readonly JobFlow $flow) {}

    /** POST /api/v1/customer/bookings/{booking}/quotations/{quotation}/approve */
    public function approve(Request $request, Booking $booking, Quotation $quotation): BookingResource
    {
        $this->authorizeCustomer($request, $booking, $quotation);
        $this->flow->approve($booking, $quotation, $request->user());

        return BookingResource::make($booking->fresh()->load(self::RELATIONS));
    }

    /** POST /api/v1/customer/bookings/{booking}/quotations/{quotation}/decline — `{reason?}` the supplier sees it. */
    public function decline(Request $request, Booking $booking, Quotation $quotation): BookingResource
    {
        $this->authorizeCustomer($request, $booking, $quotation);
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:500']]);
        $this->flow->decline($booking, $quotation, $data['reason'] ?? null, $request->user());

        return BookingResource::make($booking->fresh()->load(self::RELATIONS));
    }

    /** POST /api/v1/customer/bookings/{booking}/review — `{rating: 1–5, comment?}` once the job is completed. */
    public function review(Request $request, Booking $booking): JsonResponse
    {
        $this->authorizeCustomer($request, $booking);
        $data = $request->validate([
            'rating' => ['required', 'integer', 'between:1,5'],
            'comment' => ['nullable', 'string', 'max:1000'],
        ]);
        $this->flow->review($booking, $data['rating'], $data['comment'] ?? null, $request->user());

        return BookingResource::make($booking->fresh()->load(self::RELATIONS))->response()->setStatusCode(201);
    }

    private function authorizeCustomer(Request $request, Booking $booking, ?Quotation $quotation = null): void
    {
        // 404, not 403, so ids cannot be probed.
        abort_unless($booking->customer_id === $request->user()->id, 404);
        abort_if($quotation && $quotation->booking_id !== $booking->id, 404);
    }
}
