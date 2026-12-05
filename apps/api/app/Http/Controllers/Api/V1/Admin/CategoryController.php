<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Models\AuditLog;
use App\Models\ServiceCategory;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Categories are deactivated, never deleted, so past bookings keep their references. */
class CategoryController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return CategoryResource::collection(
            ServiceCategory::withCount('services')->with('services')->orderBy('sort_order')->orderBy('name')->get()
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());
        $data['slug'] ??= Str::slug($data['name']);
        $request->merge(['slug' => $data['slug']])->validate(['slug' => [Rule::unique('service_categories', 'slug')]]);

        $category = ServiceCategory::create($data);
        AuditLog::record($request->user(), 'category.created', $category, $data);

        return CategoryResource::make($category)->response()->setStatusCode(201);
    }

    public function update(Request $request, ServiceCategory $category): CategoryResource
    {
        $data = $request->validate($this->rules($category, partial: true));
        $before = $category->only(array_keys($data));
        $category->update($data);
        AuditLog::record($request->user(), 'category.updated', $category, ['before' => $before, 'after' => $data]);

        return CategoryResource::make($category);
    }

    private function rules(?ServiceCategory $category = null, bool $partial = false): array
    {
        $required = $partial ? 'sometimes' : 'required';

        return [
            'name' => [$required, 'string', 'max:100'],
            'slug' => ['sometimes', 'string', 'max:100', 'alpha_dash', Rule::unique('service_categories', 'slug')->ignore($category?->id)],
            'description' => ['nullable', 'string', 'max:500'],
            'icon' => ['nullable', 'string', 'max:50'],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
