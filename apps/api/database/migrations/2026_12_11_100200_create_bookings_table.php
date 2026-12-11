<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('reference', 12)->unique();
            $table->foreignUuid('customer_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('service_id')->constrained()->restrictOnDelete();
            $table->foreignUuid('area_id')->constrained()->restrictOnDelete();
            $table->text('address');
            $table->date('preferred_date');
            $table->text('notes')->nullable();
            $table->string('status', 20)->default('matching');
            $table->foreignUuid('supplier_profile_id')->nullable()->constrained()->restrictOnDelete();
            $table->time('visit_time')->nullable();
            $table->timestamp('accepted_at')->nullable();
            $table->timestamp('cancelled_at')->nullable();
            $table->string('cancelled_by', 20)->nullable();
            $table->text('cancel_reason')->nullable();
            $table->timestamps();
            $table->index('status');
            $table->index(['customer_id', 'created_at']);
            $table->index(['supplier_profile_id', 'preferred_date']);
        });
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_status_check CHECK (status IN ('matching', 'accepted', 'no_supplier', 'cancelled'))");
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_cancelled_by_check CHECK (cancelled_by IS NULL OR cancelled_by IN ('customer', 'admin'))");
        // An accepted booking always has its supplier and visit time.
        DB::statement("ALTER TABLE bookings ADD CONSTRAINT bookings_accepted_check CHECK (status <> 'accepted' OR (supplier_profile_id IS NOT NULL AND visit_time IS NOT NULL))");
    }

    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};
