<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\Service;
use App\Services\Booking\BookingMatcher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class BookingController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'supplier.user', 'quotations', 'review', 'payments', 'payout'];

    public function __construct(private readonly BookingMatcher $matcher) {}

    /** GET /api/v1/customer/bookings — newest first. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $this->matcher->expireDue();

        return BookingResource::collection(
            Booking::where('customer_id', $request->user()->id)->with(self::RELATIONS)->latest()->paginate(20),
        );
    }

    /** POST /api/v1/customer/bookings */
    public function store(Request $request): JsonResponse
    {
        $today = BookingMatcher::today();
        $data = $request->validate([
            'service_id' => ['required', 'uuid', Rule::in(Service::available()->pluck('id'))],
            'area_id' => ['required', 'uuid', Rule::exists('areas', 'id')->where('is_active', true)],
            'address' => ['required', 'string', 'max:500'],
            'preferred_date' => [
                'required', 'date_format:Y-m-d',
                'after_or_equal:'.$today->copy()->addDays(config('booking.min_days_ahead'))->format('Y-m-d'),
                'before_or_equal:'.$today->copy()->addDays(config('booking.max_days_ahead'))->format('Y-m-d'),
            ],
            'notes' => ['nullable', 'string', 'max:1000'],
        ], [
            'service_id.in' => __('This service is not available.'),
        ]);

        $area = Area::findOrFail($data['area_id']);
        if (! $area->is_open) {
            throw ValidationException::withMessages([
                'area_id' => __('NAKservis! is coming soon to :area. We are not taking bookings there yet.', ['area' => $area->name]),
            ]);
        }

        $user = $request->user();
        if (blank($user->customerProfile?->full_name)) {
            return response()->json(['message' => __('Add your name to your profile before booking.')], 409);
        }
        $open = Booking::where('customer_id', $user->id)->where('status', BookingStatus::Matching)->count();
        if ($open >= config('booking.max_open_per_customer')) {
            return response()->json([
                'message' => __('You already have :count bookings waiting for a supplier. Please wait for those first.', ['count' => $open]),
            ], 409);
        }

        $booking = DB::transaction(function () use ($data, $user) {
            $booking = Booking::create([...$data, 'customer_id' => $user->id]);
            AuditLog::record($user, 'booking.created', $booking, ['service_id' => $booking->service_id, 'area_id' => $booking->area_id]);
            $booking = Booking::whereKey($booking->id)->lockForUpdate()->first();
            $this->matcher->inviteNext($booking);

            return $booking->fresh();
        });

        return BookingResource::make($booking->load(self::RELATIONS))->response()->setStatusCode(201);
    }

    /** GET /api/v1/customer/bookings/{booking} */
    public function show(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);
        $this->matcher->expireDue();

        return BookingResource::make($booking->fresh()->load(self::RELATIONS));
    }

    /** POST /api/v1/customer/bookings/{booking}/cancel */
    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:500']]);

        $booking = $this->matcher->cancel($booking, 'customer', $data['reason'] ?? null, $request->user());

        return BookingResource::make($booking->load(self::RELATIONS));
    }

    private function authorizeOwner(Request $request, Booking $booking): void
    {
        // 404, not 403, so booking ids cannot be probed.
        abort_unless($booking->customer_id === $request->user()->id, 404);
    }
}
