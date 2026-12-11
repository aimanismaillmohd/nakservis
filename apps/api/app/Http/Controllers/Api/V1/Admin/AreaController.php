<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\VerificationStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\AreaResource;
use App\Models\Area;
use App\Models\AuditLog;
use Database\Seeders\AreaSeeder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class AreaController extends Controller
{
    /** GET /api/v1/admin/areas — all areas, hidden included, with how many approved suppliers cover each. */
    public function index(): AnonymousResourceCollection
    {
        return AreaResource::collection(Area::ordered()->withCount([
            'suppliers' => fn ($q) => $q->where('verification_status', VerificationStatus::Approved),
        ])->get());
    }

    /** POST /api/v1/admin/areas */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'state' => ['required', 'string', 'max:60'],
            'name' => ['required', 'string', 'max:100', Rule::unique('areas')->where('state', $request->input('state'))],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
            'is_open' => ['sometimes', 'boolean'],
        ], ['name.unique' => 'This area already exists in that state.']);
        $data['slug'] = AreaSeeder::slug($data['state'], $data['name']);
        $request->merge(['slug' => $data['slug']])->validate(['slug' => [Rule::unique('areas', 'slug')]]);

        $area = Area::create($data + ['is_active' => true, 'is_open' => false]);
        AuditLog::record($request->user(), 'area.created', $area, $data);

        return AreaResource::make($area)->response()->setStatusCode(201);
    }

    /** PATCH /api/v1/admin/areas/{area} — open or close for bookings, rename, reorder or hide (never deleted). */
    public function update(Request $request, Area $area): AreaResource
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:100', Rule::unique('areas')->where('state', $area->state)->ignore($area->id)],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
            'is_open' => ['sometimes', 'boolean'],
        ]);
        $before = $area->only(array_keys($data));
        $area->update($data);
        $action = match (true) {
            ($data['is_open'] ?? null) === true && ! $before['is_open'] => 'area.opened',
            ($data['is_open'] ?? null) === false && $before['is_open'] => 'area.closed',
            default => 'area.updated',
        };
        AuditLog::record($request->user(), $action, $area, ['before' => $before, 'after' => $data]);

        return AreaResource::make($area);
    }
}
