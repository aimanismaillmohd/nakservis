<?php

namespace App\Models;

use App\Enums\QuotationStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** An itemised price from the booking's supplier. Amounts are in sen (RM 1 = 100 sen). */
class Quotation extends Model
{
    use HasUuids;

    protected $fillable = ['booking_id', 'supplier_profile_id', 'items', 'total_sen', 'note'];

    protected function casts(): array
    {
        return [
            'status' => QuotationStatus::class,
            'items' => 'array',
            'total_sen' => 'integer',
            'responded_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(fn (Quotation $q) => $q->status ??= QuotationStatus::Pending);
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }
}
