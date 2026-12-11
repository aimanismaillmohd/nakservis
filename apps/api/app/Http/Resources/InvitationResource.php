<?php

namespace App\Http\Resources;

use App\Enums\InvitationStatus;
use App\Models\BookingInvitation;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * An invitation as the invited supplier sees it: the job, the area and the date,
 * but not the customer's address or contact until they accept.
 *
 * @mixin BookingInvitation
 */
class InvitationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $booking = $this->booking;
        $accepted = $this->status === InvitationStatus::Accepted;

        return [
            'id' => $this->id,
            'status' => $this->status->value,
            'expires_at' => $this->expires_at->toIso8601String(),
            'responded_at' => $this->responded_at?->toIso8601String(),
            'booking' => [
                'id' => $booking->id,
                'reference' => $booking->reference,
                'service' => ServiceResource::make($booking->service->loadMissing('category')),
                'area' => AreaResource::make($booking->area),
                'preferred_date' => $booking->preferred_date->format('Y-m-d'),
                'notes' => $booking->notes,
                'address' => $this->when($accepted, $booking->address),
            ],
        ];
    }
}
