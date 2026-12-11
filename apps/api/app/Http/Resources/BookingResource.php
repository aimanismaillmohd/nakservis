<?php

namespace App\Http\Resources;

use App\Models\Booking;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * A booking as its customer, its supplier or an admin sees it.
 * Customer and supplier see each other's name and phone only while a supplier is assigned (accepted, in progress, completed).
 *
 * @mixin Booking
 */
class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $role = $request->user()?->role?->value;
        $accepted = $this->status->hasSupplier();
        $supplier = $this->whenLoaded('supplier');
        $customer = $this->whenLoaded('customer');

        return [
            'id' => $this->id,
            'reference' => $this->reference,
            'status' => $this->status->value,
            'service' => ServiceResource::make($this->whenLoaded('service')),
            'area' => AreaResource::make($this->whenLoaded('area')),
            'address' => $this->address,
            'preferred_date' => $this->preferred_date->format('Y-m-d'),
            'notes' => $this->notes,
            'visit_time' => $this->visit_time ? substr($this->visit_time, 0, 5) : null,
            'supplier' => $this->when(
                $this->supplier_profile_id && $this->relationLoaded('supplier') && ($accepted || $role === 'admin'),
                fn () => [
                    'id' => $this->supplier->id,
                    'business_name' => $this->supplier->business_name,
                    'contact_name' => $this->supplier->contact_name,
                    'phone' => $this->supplier->user?->phone,
                ],
            ),
            'customer' => $this->when(
                $this->relationLoaded('customer') && ($role === 'admin' || ($role === 'supplier' && $accepted)),
                fn () => [
                    'name' => $this->customer->customerProfile?->full_name ?? $this->customer->name,
                    'phone' => $this->customer->phone,
                ],
            ),
            'invitations' => $this->when(
                $role === 'admin' && $this->relationLoaded('invitations'),
                fn () => $this->invitations->map(fn ($i) => [
                    'id' => $i->id,
                    'status' => $i->status->value,
                    'supplier' => ['id' => $i->supplier_profile_id, 'business_name' => $i->supplier?->business_name],
                    'sent_at' => $i->created_at?->toIso8601String(),
                    'expires_at' => $i->expires_at?->toIso8601String(),
                    'responded_at' => $i->responded_at?->toIso8601String(),
                    'decline_reason' => $i->decline_reason,
                ]),
            ),
            'quotations' => QuotationResource::collection($this->whenLoaded('quotations')),
            'review' => $this->whenLoaded('review', fn () => $this->review ? [
                'rating' => $this->review->rating,
                'comment' => $this->review->comment,
                'created_at' => $this->review->created_at?->toIso8601String(),
            ] : null),
            'final_amount_sen' => $this->final_amount_sen,
            'created_at' => $this->created_at?->toIso8601String(),
            'accepted_at' => $this->accepted_at?->toIso8601String(),
            'started_at' => $this->started_at?->toIso8601String(),
            'completed_at' => $this->completed_at?->toIso8601String(),
            'cancelled_at' => $this->cancelled_at?->toIso8601String(),
            'cancelled_by' => $this->cancelled_by,
            'cancel_reason' => $this->cancel_reason,
        ];
    }
}
