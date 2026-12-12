<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** In-app payment by FPX or Touch 'n Go, and payouts to suppliers (ADR 0007). Amounts in sen. */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('supplier_profiles', function (Blueprint $table) {
            $table->string('bank_name', 80)->nullable();
            $table->string('bank_account_holder', 120)->nullable();
            $table->text('bank_account_number')->nullable(); // encrypted by the model
        });

        Schema::create('payments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('booking_id')->constrained()->restrictOnDelete();
            $table->foreignUuid('quotation_id')->constrained()->restrictOnDelete();
            $table->foreignUuid('customer_id')->constrained('users')->restrictOnDelete();
            $table->unsignedInteger('amount_sen');
            $table->string('method', 10);
            $table->string('provider', 30);
            $table->string('provider_ref', 120)->nullable();
            $table->string('status', 20)->default('pending');
            $table->text('checkout_url')->nullable();
            $table->timestampTz('paid_at')->nullable();
            $table->timestampTz('failed_at')->nullable();
            $table->string('failure_reason', 255)->nullable();
            $table->timestampTz('refunded_at')->nullable();
            $table->string('refund_reference', 120)->nullable();
            $table->timestampsTz();
            $table->index(['booking_id', 'created_at']);
            $table->index('status');
        });
        DB::statement("ALTER TABLE payments ADD CONSTRAINT payments_status_check CHECK (status IN ('pending', 'paid', 'failed', 'refund_due', 'refunded'))");
        DB::statement("ALTER TABLE payments ADD CONSTRAINT payments_method_check CHECK (method IN ('fpx', 'tng'))");
        DB::statement("CREATE UNIQUE INDEX payments_one_pending ON payments (booking_id) WHERE status = 'pending'");
        DB::statement("CREATE UNIQUE INDEX payments_one_paid ON payments (booking_id) WHERE status = 'paid'");
        DB::statement('CREATE UNIQUE INDEX payments_provider_ref ON payments (provider, provider_ref) WHERE provider_ref IS NOT NULL');

        Schema::create('payouts', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('booking_id')->unique()->constrained()->restrictOnDelete();
            $table->foreignUuid('supplier_profile_id')->constrained()->restrictOnDelete();
            $table->unsignedInteger('gross_sen');
            $table->unsignedInteger('commission_sen');
            $table->unsignedInteger('net_sen');
            $table->string('status', 10)->default('due');
            $table->date('due_by');
            $table->timestampTz('paid_at')->nullable();
            $table->string('reference', 120)->nullable();
            $table->foreignUuid('paid_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestampsTz();
            $table->index(['status', 'due_by']);
        });
        DB::statement("ALTER TABLE payouts ADD CONSTRAINT payouts_status_check CHECK (status IN ('due', 'paid'))");
        DB::statement('ALTER TABLE payouts ADD CONSTRAINT payouts_amounts_check CHECK (net_sen = gross_sen - commission_sen)');
    }

    public function down(): void
    {
        Schema::dropIfExists('payouts');
        Schema::dropIfExists('payments');
        Schema::table('supplier_profiles', fn (Blueprint $t) => $t->dropColumn(['bank_name', 'bank_account_holder', 'bank_account_number']));
    }
};
