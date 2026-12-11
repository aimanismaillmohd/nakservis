<?php

namespace App\Http\Controllers\Api\V1\Admin;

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
    /** GET /api/v1/admin/areas — all areas, inactive included. */
    public function index(): AnonymousResourceCollection
    {
        return AreaResource::collection(Area::ordered()->get());
    }

    /** POST /api/v1/admin/areas */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'state' => ['required', 'string', 'max:60'],
            'name' => ['required', 'string', 'max:100', Rule::unique('areas')->where('state', $request->input('state'))],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ], ['name.unique' => 'This area already exists in that state.']);
        $data['slug'] = AreaSeeder::slug($data['state'], $data['name']);
        $request->merge(['slug' => $data['slug']])->validate(['slug' => [Rule::unique('areas', 'slug')]]);

        $area = Area::create($data);
        AuditLog::record($request->user(), 'area.created', $area, $data);

        return AreaResource::make($area)->response()->setStatusCode(201);
    }

    /** PATCH /api/v1/admin/areas/{area} — rename, reorder or deactivate (areas are never deleted). */
    public function update(Request $request, Area $area): AreaResource
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:100', Rule::unique('areas')->where('state', $area->state)->ignore($area->id)],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
        $before = $area->only(array_keys($data));
        $area->update($data);
        AuditLog::record($request->user(), 'area.updated', $area, ['before' => $before, 'after' => $data]);

        return AreaResource::make($area);
    }
}
