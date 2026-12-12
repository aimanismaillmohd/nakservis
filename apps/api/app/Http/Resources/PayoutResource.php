<?php

namespace App\Http\Resources;

use App\Models\Payout;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Admin only: includes the supplier's full bank account so the transfer can be made. @mixin Payout */
class PayoutResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $s = $this->supplier;

        return [
            'id' => $this->id,
            'status' => $this->status,
            'gross_sen' => $this->gross_sen,
            'commission_sen' => $this->commission_sen,
            'net_sen' => $this->net_sen,
            'due_by' => $this->due_by?->format('Y-m-d'),
            'paid_at' => $this->paid_at?->toIso8601String(),
            'reference' => $this->reference,
            'booking' => ['id' => $this->booking_id, 'reference' => $this->booking?->reference, 'completed_at' => $this->booking?->completed_at?->toIso8601String()],
            'supplier' => [
                'id' => $s?->id,
                'business_name' => $s?->business_name,
                'bank_name' => $s?->bank_name,
                'bank_account_holder' => $s?->bank_account_holder,
                'bank_account_number' => $s?->bank_account_number,
            ],
        ];
    }
}
