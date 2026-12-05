<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Relations\Pivot;

class SupplierService extends Pivot
{
    use HasUuids;

    protected $table = 'supplier_services';

    public $incrementing = false;

    protected $keyType = 'string';
}
