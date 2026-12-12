<?php

namespace App\Http\Resources;

use App\Enums\UserRole;
use App\Models\SupplierProfile;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin SupplierProfile */
class SupplierProfileResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'business_name' => $this->business_name,
            'business_type' => $this->business_type,
            'ssm_number' => $this->ssm_number,
            'contact_name' => $this->contact_name,
            'service_area' => $this->service_area,
            'bio' => $this->bio,
            'team_size' => $this->team_size,
            'preferred_language' => $this->preferred_language ?? 'ms',
            // The supplier's share of each payment (ADR 0007); shown to suppliers and admins only.
            'payout_percent' => $this->when(
                in_array($request->user()?->role, [UserRole::Supplier, UserRole::Admin], true),
                fn () => 100 - config('payments.commission_percent'),
            ),
            'verification_status' => $this->verification_status->value,
            'submitted_at' => $this->submitted_at?->toIso8601String(),
            'verified_at' => $this->verified_at?->toIso8601String(),
            'rejection_reason' => $this->rejection_reason,
            'services' => ServiceResource::collection($this->whenLoaded('services')),
            'availability' => AvailabilityResource::collection($this->whenLoaded('availabilities')),
            'areas' => AreaResource::collection($this->whenLoaded('areas')),
            'rating' => $this->when($this->reviews_count !== null, fn () => [
                'average' => $this->reviews_count ? round((float) $this->reviews_avg_rating, 1) : null,
                'count' => (int) $this->reviews_count,
            ]),
            'phone' => $this->whenLoaded('user', fn () => $this->user->phone),
            // Masked everywhere except the admin payouts list (PayoutResource).
            'bank_account' => $this->bank_name ? [
                'bank_name' => $this->bank_name,
                'account_holder' => $this->bank_account_holder,
                'account_number_last4' => substr((string) $this->bank_account_number, -4),
            ] : null,
        ];
    }
}
