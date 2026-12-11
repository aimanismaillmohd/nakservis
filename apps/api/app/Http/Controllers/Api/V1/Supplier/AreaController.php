<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Http\Resources\AreaResource;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class AreaController extends Controller
{
    /** GET /api/v1/supplier/areas */
    public function index(Request $request): AnonymousResourceCollection
    {
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);

        return AreaResource::collection($profile->areas()->ordered()->get());
    }

    /** PUT /api/v1/supplier/areas — replaces the districts covered. Unopened districts are allowed: bookings start when they open. */
    public function update(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'area_ids' => ['present', 'array', 'max:200'],
            'area_ids.*' => ['uuid', 'distinct', Rule::exists('areas', 'id')->where('is_active', true)],
        ]);

        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $profile->areas()->sync($data['area_ids']);

        return AreaResource::collection($profile->areas()->ordered()->get());
    }
}
