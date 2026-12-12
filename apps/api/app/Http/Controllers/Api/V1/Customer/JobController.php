<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Quotation;
use App\Services\Jobs\JobFlow;
use App\Services\Payments\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** The customer's side of a job: pay for or decline quotations, rate the supplier (ADR 0006, 0007). */
class JobController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'supplier.user', 'quotations', 'review', 'payments', 'payout'];

    public function __construct(private readonly JobFlow $flow, private readonly PaymentService $payments) {}

    /**
     * POST /api/v1/customer/bookings/{booking}/quotations/{quotation}/pay — `{method: fpx|tng}`.
     * Returns the checkout page to open. The quotation is approved once the payment succeeds (ADR 0007).
     */
    public function pay(Request $request, Booking $booking, Quotation $quotation): JsonResponse
    {
        $this->authorizeCustomer($request, $booking, $quotation);
        $data = $request->validate(['method' => ['required', Rule::in(array_keys(config('payments.methods')))]]);
        $payment = $this->payments->start($booking, $quotation, $data['method'], $request->user());

        return response()->json(['data' => [
            'payment_id' => $payment->id,
            'status' => $payment->status->value,
            'amount_sen' => $payment->amount_sen,
            'method' => $payment->method,
            'checkout_url' => $payment->checkout_url,
        ]], 201);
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
