<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Relations\Pivot;

class SupplierArea extends Pivot
{
    use HasUuids;

    protected $table = 'supplier_areas';

    public $incrementing = false;

    protected $keyType = 'string';
}
