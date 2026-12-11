<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** Sprint 3: after a supplier accepts, the job can start (with an approved quotation) and be completed (ADR 0006). */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('bookings', function (Blueprint $table) {
            $table->timestampTz('started_at')->nullable()->after('accepted_at');
            $table->timestampTz('completed_at')->nullable()->after('started_at');
            // The approved quotation's total, fixed when the job is completed. Paid to the supplier directly for now.
            $table->unsignedInteger('final_amount_sen')->nullable()->after('completed_at');
        });

        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_status_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_status_check CHECK (status IN ('matching', 'accepted', 'in_progress', 'completed', 'no_supplier', 'cancelled'))");
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_accepted_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_accepted_check CHECK (status NOT IN ('accepted', 'in_progress', 'completed') OR (supplier_profile_id IS NOT NULL AND visit_time IS NOT NULL))");
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_completed_check CHECK (status <> 'completed' OR (completed_at IS NOT NULL AND final_amount_sen IS NOT NULL))");
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_completed_check');
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_accepted_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_accepted_check CHECK (status <> 'accepted' OR (supplier_profile_id IS NOT NULL AND visit_time IS NOT NULL))");
        DB::statement('ALTER TABLE bookings DROP CONSTRAINT bookings_status_check');
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_status_check CHECK (status IN ('matching', 'accepted', 'no_supplier', 'cancelled'))");
        Schema::table('bookings', fn (Blueprint $table) => $table->dropColumn(['started_at', 'completed_at', 'final_amount_sen']));
    }
};
