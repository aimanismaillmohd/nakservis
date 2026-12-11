<?php

use Database\Seeders\AreaSeeder;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Areas become Malaysian districts with an open / not open status (ADR 0005).
 * A database that already holds the Sprint 2 Klang Valley areas is converted here, so suppliers' choices and
 * bookings move to the matching district. A new database gets its districts from `migrate --seed` as before.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('areas', function (Blueprint $table) {
            $table->boolean('is_open')->default(false)->after('is_active');
        });

        if (DB::table('areas')->exists()) {
            (new AreaSeeder)->run();
            // Rows kept from Sprint 2 (e.g. Klang, Putrajaya) existed before this column: open the launch districts once.
            DB::table('areas')->whereIn('slug', AreaSeeder::OPEN_AT_LAUNCH)->update(['is_open' => true]);
        }
    }

    public function down(): void
    {
        Schema::table('areas', function (Blueprint $table) {
            $table->dropColumn('is_open');
        });
    }
};
