<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('supplier_services', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('supplier_profile_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('service_id')->constrained()->restrictOnDelete();
            $table->timestamps();
            $table->unique(['supplier_profile_id', 'service_id']);
            $table->index('service_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('supplier_services');
    }
};
