<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('supplier_profiles', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('business_name')->nullable();
            $table->string('business_type', 20)->nullable();
            $table->string('ssm_number', 30)->nullable();
            $table->string('contact_name')->nullable();
            $table->string('service_area')->nullable();
            $table->text('bio')->nullable();
            $table->string('verification_status', 20)->default('draft');
            $table->timestamp('submitted_at')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->foreignUuid('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('rejection_reason')->nullable();
            $table->timestamps();
            $table->index('verification_status');
        });

        DB::statement("ALTER TABLE supplier_profiles ADD CONSTRAINT supplier_profiles_status_check CHECK (verification_status IN ('draft', 'pending', 'approved', 'rejected', 'suspended'))");
        DB::statement("ALTER TABLE supplier_profiles ADD CONSTRAINT supplier_profiles_type_check CHECK (business_type IS NULL OR business_type IN ('individual', 'company'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('supplier_profiles');
    }
};
