<?php

namespace App\Models;

use App\Enums\VerificationStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class SupplierProfile extends Model
{
    use HasUuids;

    public const IDENTITY_FIELDS = ['business_name', 'business_type', 'ssm_number'];

    protected $fillable = [
        'user_id', 'business_name', 'business_type', 'ssm_number', 'contact_name', 'service_area', 'bio', 'team_size', 'preferred_language',
    ];

    protected $hidden = ['bank_account_number'];

    protected function casts(): array
    {
        return [
            'verification_status' => VerificationStatus::class,
            'submitted_at' => 'datetime',
            'verified_at' => 'datetime',
            'bank_account_number' => 'encrypted',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function services(): BelongsToMany
    {
        return $this->belongsToMany(Service::class, 'supplier_services')
            ->using(SupplierService::class)
            ->withTimestamps();
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    public function areas(): BelongsToMany
    {
        return $this->belongsToMany(Area::class, 'supplier_areas')
            ->using(SupplierArea::class)
            ->withTimestamps();
    }

    public function invitations(): HasMany
    {
        return $this->hasMany(BookingInvitation::class);
    }

    public function availabilities(): HasMany
    {
        return $this->hasMany(SupplierAvailability::class)->orderBy('day_of_week')->orderBy('start_time');
    }
}
