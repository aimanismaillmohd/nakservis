<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Http\Resources\AvailabilityResource;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class AvailabilityController extends Controller
{
    /** GET /api/v1/supplier/availability */
    public function index(Request $request): AnonymousResourceCollection
    {
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);

        return AvailabilityResource::collection($profile->availabilities);
    }

    /** PUT /api/v1/supplier/availability — replaces the weekly schedule. */
    public function update(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'slots' => ['present', 'array', 'max:42'],
            'slots.*.day_of_week' => ['required', 'integer', 'between:0,6'],
            'slots.*.start_time' => ['required', 'date_format:H:i'],
            'slots.*.end_time' => ['required', 'date_format:H:i', 'after:slots.*.start_time'],
        ]);

        $this->rejectOverlaps($data['slots']);

        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        DB::transaction(function () use ($profile, $data) {
            $profile->availabilities()->delete();
            $profile->availabilities()->createMany($data['slots']);
        });

        return AvailabilityResource::collection($profile->fresh()->availabilities);
    }

    private function rejectOverlaps(array $slots): void
    {
        $byDay = collect($slots)->groupBy('day_of_week');
        foreach ($byDay as $day => $daySlots) {
            $sorted = $daySlots->sortBy('start_time')->values();
            for ($i = 1; $i < $sorted->count(); $i++) {
                if ($sorted[$i]['start_time'] < $sorted[$i - 1]['end_time']) {
                    throw ValidationException::withMessages(['slots' => __('Time slots overlap on day :day.', ['day' => $day])]);
                }
            }
        }
    }
}
