<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** What NAKservis! owes a supplier for a completed job: paid amount minus commission (ADR 0007). */
class Payout extends Model
{
    use HasUuids;

    protected $fillable = ['booking_id', 'supplier_profile_id', 'gross_sen', 'commission_sen', 'net_sen', 'due_by'];

    protected function casts(): array
    {
        return [
            'gross_sen' => 'integer',
            'commission_sen' => 'integer',
            'net_sen' => 'integer',
            'due_by' => 'date:Y-m-d',
            'paid_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(fn (Payout $p) => $p->status ??= 'due');
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function supplier(): BelongsTo
    {
        return $this->belongsTo(SupplierProfile::class, 'supplier_profile_id');
    }
}
