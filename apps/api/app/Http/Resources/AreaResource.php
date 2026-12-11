<?php

namespace App\Http\Resources;

use App\Models\Area;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Area */
class AreaResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'state' => $this->state,
            'name' => $this->name,
            'slug' => $this->slug,
            'is_open' => $this->is_open,
            'sort_order' => $this->when($request->user()?->role?->value === 'admin', $this->sort_order),
            'is_active' => $this->when($request->user()?->role?->value === 'admin', $this->is_active),
            'approved_suppliers_count' => $this->whenCounted('suppliers'),
        ];
    }
}
