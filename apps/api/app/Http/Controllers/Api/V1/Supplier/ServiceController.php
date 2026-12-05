<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Http\Resources\ServiceResource;
use App\Models\Service;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class ServiceController extends Controller
{
    /** GET /api/v1/supplier/services */
    public function index(Request $request): AnonymousResourceCollection
    {
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);

        return ServiceResource::collection($profile->services()->with('category')->orderBy('name')->get());
    }

    /** PUT /api/v1/supplier/services — replaces the full list of services offered. */
    public function update(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'service_ids' => ['present', 'array', 'max:50'],
            'service_ids.*' => ['uuid', 'distinct', Rule::exists('services', 'id')->where('is_active', true)],
        ]);

        // Only services whose category is also active.
        $ids = Service::available()->whereIn('id', $data['service_ids'])->pluck('id');
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $profile->services()->sync($ids);

        return ServiceResource::collection($profile->services()->with('category')->orderBy('name')->get());
    }
}
