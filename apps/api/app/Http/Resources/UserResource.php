<?php

namespace App\Http\Resources;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin User */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'phone' => $this->phone,
            'email' => $this->email,
            'role' => $this->role->value,
            'status' => $this->status->value,
            'customer_profile' => $this->when(
                $this->role === UserRole::Customer,
                fn () => CustomerProfileResource::make($this->customerProfile),
            ),
            'supplier_profile' => $this->when(
                $this->role === UserRole::Supplier,
                fn () => SupplierProfileResource::make($this->supplierProfile),
            ),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
