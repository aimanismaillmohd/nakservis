<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Services\Jobs\JobFlow;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Bookings this supplier accepted, and the work on them (ADR 0006). */
class JobController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'customer.customerProfile', 'supplier.user', 'quotations', 'review', 'payments', 'payout'];

    public function __construct(private readonly JobFlow $flow) {}

    /**
     * GET /api/v1/supplier/jobs?scope=upcoming|past
     * upcoming: accepted or in progress, soonest first. past: completed or cancelled, latest first.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['scope' => ['nullable', 'in:upcoming,past']]);
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $past = $request->query('scope') === 'past';
        $statuses = $past
            ? [BookingStatus::Completed, BookingStatus::Cancelled]
            : [BookingStatus::Accepted, BookingStatus::InProgress];

        $jobs = Booking::where('supplier_profile_id', $profile->id)
            ->whereIn('status', $statuses)
            ->with(self::RELATIONS)
            ->orderBy('preferred_date', $past ? 'desc' : 'asc')
            ->orderBy('visit_time', $past ? 'desc' : 'asc')
            ->paginate(20);

        return BookingResource::collection($jobs);
    }

    /** GET /api/v1/supplier/jobs/{booking} */
    public function show(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeSupplier($request, $booking);

        return BookingResource::make($booking->load(self::RELATIONS));
    }

    /** POST /api/v1/supplier/jobs/{booking}/quotations — `{items: [{description, quantity, unit_price_sen}], note?}` */
    public function quote(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeSupplier($request, $booking);
        $data = $request->validate([
            'items' => ['required', 'array', 'min:1', 'max:'.config('booking.max_quotation_items')],
            'items.*.description' => ['required', 'string', 'max:200'],
            'items.*.quantity' => ['required', 'integer', 'min:1', 'max:999'],
            'items.*.unit_price_sen' => ['required', 'integer', 'min:0', 'max:'.config('booking.max_quotation_total_sen')],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);

        $this->flow->sendQuotation($booking, $data['items'], $data['note'] ?? null, $request->user());

        return BookingResource::make($booking->fresh()->load(self::RELATIONS));
    }

    /** POST /api/v1/supplier/jobs/{booking}/start — needs an approved quotation. */
    public function start(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeSupplier($request, $booking);

        return BookingResource::make($this->flow->start($booking, $request->user())->load(self::RELATIONS));
    }

    /** POST /api/v1/supplier/jobs/{booking}/complete */
    public function complete(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeSupplier($request, $booking);

        return BookingResource::make($this->flow->complete($booking, $request->user())->load(self::RELATIONS));
    }

    private function authorizeSupplier(Request $request, Booking $booking): void
    {
        abort_unless($booking->supplier_profile_id !== null
            && $booking->supplier_profile_id === $request->user()->supplierProfile?->id, 404);
    }
}
