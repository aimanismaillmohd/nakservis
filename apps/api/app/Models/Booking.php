<?php

namespace App\Models;

use App\Enums\BookingStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Carbon;

class Booking extends Model
{
    use HasUuids;

    protected $fillable = ['customer_id', 'service_id', 'area_id', 'address', 'preferred_date', 'notes'];

    protected function casts(): array
    {
        return [
            'status' => BookingStatus::class,
            'preferred_date' => 'date:Y-m-d',
            'accepted_at' => 'datetime',
            'cancelled_at' => 'datetime',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
            'final_amount_sen' => 'integer',
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (Booking $booking) {
            $booking->reference ??= self::newReference();
            $booking->status ??= BookingStatus::Matching;
        });
    }

    /** `NKS-` and 6 characters without look-alikes (no 0/O, 1/I/L). */
    public static function newReference(): string
    {
        $alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
        do {
            $code = '';
            for ($i = 0; $i < 6; $i++) {
                $code .= $alphabet[random_int(0, strlen($alphabet) - 1)];
            }
            $reference = 'NKS-'.$code;
        } while (self::where('reference', $reference)->exists());

        return $reference;
    }

    /** Midnight at the start of the preferred date, Malaysian time. */
    public function preferredDayStart(): Carbon
    {
        return Carbon::parse($this->preferred_date->format('Y-m-d'), config('booking.timezone'))->startOfDay();
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'customer_id');
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(Service::class);
    }

    public function area(): BelongsTo
    {
        return $this->belongsTo(Area::class);
    }

    public function supplier(): BelongsTo
    {
        return $this->belongsTo(SupplierProfile::class, 'supplier_profile_id');
    }

    public function invitations(): HasMany
    {
        return $this->hasMany(BookingInvitation::class)->orderBy('created_at');
    }

    /** Newest first. */
    public function quotations(): HasMany
    {
        return $this->hasMany(Quotation::class)->latest()->orderByDesc('id');
    }

    /** Newest first. */
    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class)->latest()->orderByDesc('id');
    }

    public function payout(): HasOne
    {
        return $this->hasOne(Payout::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }
}
