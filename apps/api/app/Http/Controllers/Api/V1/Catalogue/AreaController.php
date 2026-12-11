<?php

namespace App\Http\Controllers\Api\V1\Catalogue;

use App\Http\Controllers\Controller;
use App\Http\Resources\AreaResource;
use App\Models\Area;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class AreaController extends Controller
{
    /** GET /api/v1/areas — public, active areas by state. */
    public function index(): AnonymousResourceCollection
    {
        return AreaResource::collection(Area::active()->ordered()->get());
    }
}
