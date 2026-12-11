<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('quotations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('supplier_profile_id')->constrained()->restrictOnDelete();
            $table->string('status', 20)->default('pending');
            // [{description, quantity, unit_price_sen, amount_sen}]; amounts in sen (RM 1 = 100).
            $table->jsonb('items');
            $table->unsignedInteger('total_sen');
            $table->text('note')->nullable();
            $table->timestampTz('responded_at')->nullable();
            $table->string('decline_reason', 500)->nullable();
            $table->timestampsTz();
            $table->index(['booking_id', 'created_at']);
        });

        DB::statement("ALTER TABLE quotations ADD CONSTRAINT quotations_status_check CHECK (status IN ('pending', 'approved', 'declined', 'replaced', 'withdrawn'))");
        DB::statement("CREATE UNIQUE INDEX quotations_one_pending ON quotations (booking_id) WHERE status = 'pending'");
        DB::statement("CREATE UNIQUE INDEX quotations_one_approved ON quotations (booking_id) WHERE status = 'approved'");
    }

    public function down(): void
    {
        Schema::dropIfExists('quotations');
    }
};
