<?php

namespace App\Http\Controllers\Api\V1\Catalogue;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Models\ServiceCategory;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class CategoryController extends Controller
{
    /** GET /api/v1/categories — public. */
    public function index(): AnonymousResourceCollection
    {
        $categories = ServiceCategory::active()
            ->withCount(['services' => fn ($q) => $q->where('is_active', true)])
            ->orderBy('sort_order')->orderBy('name')->get();

        return CategoryResource::collection($categories);
    }

    /** GET /api/v1/categories/{slug} — public, with its active services. */
    public function show(string $slug): CategoryResource
    {
        $category = ServiceCategory::active()->where('slug', $slug)
            ->with(['services' => fn ($q) => $q->where('is_active', true)])
            ->firstOrFail();

        return CategoryResource::make($category);
    }
}
