<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** How many workers the supplier has to do jobs (including the owner). Required to submit. */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('supplier_profiles', function (Blueprint $table) {
            $table->unsignedSmallInteger('team_size')->nullable()->after('bio');
        });
        DB::statement('ALTER TABLE supplier_profiles ADD CONSTRAINT supplier_profiles_team_size_check CHECK (team_size IS NULL OR team_size BETWEEN 1 AND 500)');
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE supplier_profiles DROP CONSTRAINT IF EXISTS supplier_profiles_team_size_check');
        Schema::table('supplier_profiles', function (Blueprint $table) {
            $table->dropColumn('team_size');
        });
    }
};
