<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('supplier_areas', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('supplier_profile_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('area_id')->constrained()->restrictOnDelete();
            $table->timestamps();
            $table->unique(['supplier_profile_id', 'area_id']);
            $table->index('area_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('supplier_areas');
    }
};
