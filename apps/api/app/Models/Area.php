<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

/** A district suppliers cover and customers book in, e.g. Selangor › Petaling. Bookable only when open. */
class Area extends Model
{
    use HasFactory, HasUuids;

    protected $fillable = ['state', 'name', 'slug', 'sort_order', 'is_active', 'is_open'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean', 'is_open' => 'boolean', 'sort_order' => 'integer'];
    }

    public function scopeActive(Builder $query): void
    {
        $query->where('is_active', true);
    }

    public function suppliers(): BelongsToMany
    {
        return $this->belongsToMany(SupplierProfile::class, 'supplier_areas')->using(SupplierArea::class)->withTimestamps();
    }

    public function scopeOrdered(Builder $query): void
    {
        $query->orderBy('state')->orderBy('sort_order')->orderBy('name');
    }
}
