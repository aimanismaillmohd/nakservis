<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\ServiceResource;
use App\Models\AuditLog;
use App\Models\Service;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Services are deactivated, never deleted. */
class ServiceController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());
        $data['slug'] ??= Str::slug($data['name']);
        $request->merge(['slug' => $data['slug']])->validate(['slug' => [Rule::unique('services', 'slug')]]);

        $service = Service::create($data);
        AuditLog::record($request->user(), 'service.created', $service, $data);

        return ServiceResource::make($service->load('category'))->response()->setStatusCode(201);
    }

    public function update(Request $request, Service $service): ServiceResource
    {
        $data = $request->validate($this->rules($service, partial: true));
        $before = $service->only(array_keys($data));
        $service->update($data);
        AuditLog::record($request->user(), 'service.updated', $service, ['before' => $before, 'after' => $data]);

        return ServiceResource::make($service->load('category'));
    }

    private function rules(?Service $service = null, bool $partial = false): array
    {
        $required = $partial ? 'sometimes' : 'required';

        return [
            'service_category_id' => [$required, 'uuid', Rule::exists('service_categories', 'id')],
            'name' => [$required, 'string', 'max:100'],
            'slug' => ['sometimes', 'string', 'max:100', 'alpha_dash', Rule::unique('services', 'slug')->ignore($service?->id)],
            'description' => ['nullable', 'string', 'max:500'],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
