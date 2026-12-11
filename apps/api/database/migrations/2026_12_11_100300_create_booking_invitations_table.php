<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('booking_invitations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignUuid('supplier_profile_id')->constrained()->restrictOnDelete();
            $table->string('status', 20)->default('pending');
            $table->timestamp('expires_at');
            $table->timestamp('responded_at')->nullable();
            $table->text('decline_reason')->nullable();
            $table->timestamps();
            $table->unique(['booking_id', 'supplier_profile_id']);
            $table->index(['supplier_profile_id', 'status']);
            $table->index(['status', 'expires_at']);
        });
        DB::statement("ALTER TABLE booking_invitations ADD CONSTRAINT booking_invitations_status_check CHECK (status IN ('pending', 'accepted', 'declined', 'expired', 'withdrawn'))");
        // One supplier at a time: at most one open invitation per booking.
        DB::statement("CREATE UNIQUE INDEX booking_invitations_one_pending ON booking_invitations (booking_id) WHERE status = 'pending'");
    }

    public function down(): void
    {
        Schema::dropIfExists('booking_invitations');
    }
};
