<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('supplier_availabilities', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('supplier_profile_id')->constrained()->cascadeOnDelete();
            $table->unsignedSmallInteger('day_of_week'); // 0 = Sunday … 6 = Saturday
            $table->time('start_time');
            $table->time('end_time');
            $table->timestamps();
            $table->index(['supplier_profile_id', 'day_of_week']);
        });

        DB::statement('ALTER TABLE supplier_availabilities ADD CONSTRAINT supplier_availabilities_day_check CHECK (day_of_week BETWEEN 0 AND 6)');
        DB::statement('ALTER TABLE supplier_availabilities ADD CONSTRAINT supplier_availabilities_time_check CHECK (end_time > start_time)');
    }

    public function down(): void
    {
        Schema::dropIfExists('supplier_availabilities');
    }
};
