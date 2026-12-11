<?php

namespace Tests\Feature\Admin;

use App\Enums\VerificationStatus;
use App\Models\AuditLog;
use App\Models\SupplierProfile;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use LogicException;
use Tests\TestCase;

class SupplierVerificationTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private SupplierProfile $profile;

    protected function setUp(): void
    {
        parent::setUp();
        $this->admin = User::factory()->admin()->create();
        $supplier = User::factory()->supplier()->create();
        $this->profile = $supplier->supplierProfile()->create(['business_name' => 'Kilat Electrical']);
        $this->profile->forceFill(['verification_status' => VerificationStatus::Pending, 'submitted_at' => now()])->save();
    }

    public function test_admin_lists_pending_suppliers(): void
    {
        $this->actingAs($this->admin)->getJson('/api/v1/admin/suppliers?status=pending')
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.business_name', 'Kilat Electrical');
    }

    public function test_admin_approves_supplier_and_it_is_audited(): void
    {
        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/approve")
            ->assertOk()->assertJsonPath('data.verification_status', 'approved');

        $this->assertSame($this->admin->id, $this->profile->fresh()->verified_by);
        $log = AuditLog::where('action', 'supplier.approved')->sole();
        $this->assertSame($this->admin->id, $log->actor_id);
    }

    public function test_application_cannot_be_decided_twice(): void
    {
        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/approve")->assertOk();
        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/reject", ['reason' => 'x'])->assertStatus(409);
    }

    public function test_rejection_needs_a_reason_which_the_supplier_sees(): void
    {
        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/reject")
            ->assertJsonValidationErrors('reason');

        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/reject", ['reason' => 'SSM certificate unreadable'])
            ->assertOk()->assertJsonPath('data.verification_status', 'rejected');

        $this->actingAs($this->profile->user)->getJson('/api/v1/supplier/profile')
            ->assertJsonPath('data.rejection_reason', 'SSM certificate unreadable');
    }

    public function test_audit_logs_cannot_be_changed(): void
    {
        $this->actingAs($this->admin)->postJson("/api/v1/admin/suppliers/{$this->profile->id}/approve");
        $log = AuditLog::firstOrFail();

        $this->expectException(LogicException::class);
        $log->update(['action' => 'tampered']);
    }

    public function test_suspending_a_user_revokes_their_tokens(): void
    {
        $customer = User::factory()->create();
        $customer->createToken('phone');

        $this->actingAs($this->admin)->patchJson("/api/v1/admin/users/{$customer->id}/status", ['status' => 'suspended', 'reason' => 'Fraud report'])
            ->assertOk()->assertJsonPath('data.status', 'suspended');

        $this->assertSame(0, $customer->tokens()->count());
    }
}
