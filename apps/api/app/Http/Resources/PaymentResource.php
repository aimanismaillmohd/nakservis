<?php

namespace App\Http\Resources;

use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Admin view of a payment. @mixin Payment */
class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status->value,
            'method' => $this->method,
            'provider' => $this->provider,
            'provider_ref' => $this->provider_ref,
            'amount_sen' => $this->amount_sen,
            'paid_at' => $this->paid_at?->toIso8601String(),
            'failure_reason' => $this->failure_reason,
            'refunded_at' => $this->refunded_at?->toIso8601String(),
            'refund_reference' => $this->refund_reference,
            'created_at' => $this->created_at?->toIso8601String(),
            'booking' => ['id' => $this->booking_id, 'reference' => $this->booking?->reference, 'status' => $this->booking?->status?->value],
        ];
    }
}
