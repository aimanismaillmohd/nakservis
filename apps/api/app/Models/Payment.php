<?php

namespace App\Models;

use App\Enums\PaymentStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** A customer's in-app payment for a quotation, by FPX or Touch 'n Go (ADR 0007). Amounts in sen. */
class Payment extends Model
{
    use HasUuids;

    protected $fillable = ['booking_id', 'quotation_id', 'customer_id', 'amount_sen', 'method', 'provider'];

    protected function casts(): array
    {
        return [
            'status' => PaymentStatus::class,
            'amount_sen' => 'integer',
            'paid_at' => 'datetime',
            'failed_at' => 'datetime',
            'refunded_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(fn (Payment $p) => $p->status ??= PaymentStatus::Pending);
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function quotation(): BelongsTo
    {
        return $this->belongsTo(Quotation::class);
    }
}
