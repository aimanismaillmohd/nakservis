<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Services\Booking\BookingMatcher;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Bookings this supplier accepted. */
class JobController extends Controller
{
    private const RELATIONS = ['service.category', 'area', 'customer.customerProfile', 'supplier.user'];

    /** GET /api/v1/supplier/jobs?scope=upcoming|past — upcoming: today onwards, soonest first. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['scope' => ['nullable', 'in:upcoming,past']]);
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $today = BookingMatcher::today()->format('Y-m-d');
        $past = $request->query('scope') === 'past';

        $jobs = Booking::where('supplier_profile_id', $profile->id)
            ->where('preferred_date', $past ? '<' : '>=', $today)
            ->with(self::RELATIONS)
            ->orderBy('preferred_date', $past ? 'desc' : 'asc')
            ->orderBy('visit_time', $past ? 'desc' : 'asc')
            ->paginate(20);

        return BookingResource::collection($jobs);
    }

    /** GET /api/v1/supplier/jobs/{booking} */
    public function show(Request $request, Booking $booking): BookingResource
    {
        abort_unless($booking->supplier_profile_id !== null
            && $booking->supplier_profile_id === $request->user()->supplierProfile?->id, 404);

        return BookingResource::make($booking->load(self::RELATIONS));
    }
}
