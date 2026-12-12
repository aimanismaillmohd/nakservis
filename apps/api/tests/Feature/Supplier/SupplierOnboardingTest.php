<?php

namespace Tests\Feature\Supplier;

use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Service;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SupplierOnboardingTest extends TestCase
{
    use RefreshDatabase;

    private User $supplier;

    protected function setUp(): void
    {
        parent::setUp();
        $this->supplier = User::factory()->supplier()->create();
        $this->supplier->supplierProfile()->create([]);
    }

    private function completeProfile(): void
    {
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', [
            'business_name' => 'Ahmad Cool Services', 'business_type' => 'company', 'ssm_number' => '202301012345',
            'contact_name' => 'Ahmad', 'service_area' => 'Kuala Lumpur', 'team_size' => 4,
        ])->assertOk()->assertJsonPath('data.team_size', 4)->assertJsonPath('data.payout_percent', 75);
        $service = Service::factory()->create();
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/services', ['service_ids' => [$service->id]])->assertOk();
        $area = Area::factory()->create();
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/areas', ['area_ids' => [$area->id]])->assertOk();
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/bank-account', [
            'bank_name' => 'Test Bank', 'account_holder' => 'Ahmad Cool Services', 'account_number' => '1234567890',
        ])->assertOk();
    }

    public function test_company_requires_ssm_number(): void
    {
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', [
            'business_name' => 'X', 'business_type' => 'company',
        ])->assertJsonValidationErrors('ssm_number');
    }

    public function test_submit_lists_missing_fields(): void
    {
        $this->actingAs($this->supplier)->postJson('/api/v1/supplier/profile/submit')
            ->assertUnprocessable()
            ->assertJsonPath('missing', ['business_name', 'business_type', 'contact_name', 'team_size', 'services', 'areas', 'bank_account']);
    }

    public function test_complete_profile_is_submitted_for_review(): void
    {
        $this->completeProfile();

        $this->actingAs($this->supplier)->postJson('/api/v1/supplier/profile/submit')
            ->assertOk()->assertJsonPath('data.verification_status', 'pending');

        $this->assertSame(1, AuditLog::where('action', 'supplier.submitted')->count());
        $this->actingAs($this->supplier)->postJson('/api/v1/supplier/profile/submit')->assertStatus(409);
    }

    public function test_identity_fields_are_locked_during_review_but_bio_is_not(): void
    {
        $this->completeProfile();
        $this->actingAs($this->supplier)->postJson('/api/v1/supplier/profile/submit')->assertOk();

        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['business_name' => 'New Name'])->assertStatus(409);
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['bio' => '10 years experience'])->assertOk();
    }

    public function test_inactive_services_cannot_be_selected(): void
    {
        $inactive = Service::factory()->create(['is_active' => false]);

        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/services', ['service_ids' => [$inactive->id]])
            ->assertJsonValidationErrors('service_ids.0');
    }

    public function test_weekly_availability_is_replaced(): void
    {
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/availability', ['slots' => [
            ['day_of_week' => 1, 'start_time' => '09:00', 'end_time' => '13:00'],
            ['day_of_week' => 1, 'start_time' => '14:00', 'end_time' => '18:00'],
        ]])->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('data.0.start_time', '09:00');

        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/availability', ['slots' => [
            ['day_of_week' => 6, 'start_time' => '10:00', 'end_time' => '12:00'],
        ]])->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_overlapping_or_backwards_slots_are_rejected(): void
    {
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/availability', ['slots' => [
            ['day_of_week' => 1, 'start_time' => '09:00', 'end_time' => '13:00'],
            ['day_of_week' => 1, 'start_time' => '12:00', 'end_time' => '15:00'],
        ]])->assertJsonValidationErrors('slots');

        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/availability', ['slots' => [
            ['day_of_week' => 2, 'start_time' => '15:00', 'end_time' => '09:00'],
        ]])->assertJsonValidationErrors('slots.0.end_time');
    }

    public function test_team_size_must_be_between_1_and_500(): void
    {
        foreach ([0, 501, 'many'] as $bad) {
            $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['team_size' => $bad])
                ->assertUnprocessable()->assertJsonValidationErrors('team_size');
        }
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['team_size' => 12])
            ->assertOk()->assertJsonPath('data.team_size', 12);
    }

    public function test_supplier_chooses_the_app_language(): void
    {
        $this->actingAs($this->supplier)->getJson('/api/v1/supplier/profile')->assertJsonPath('data.preferred_language', 'ms');
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['preferred_language' => 'en'])
            ->assertOk()->assertJsonPath('data.preferred_language', 'en');
        $this->actingAs($this->supplier)->putJson('/api/v1/supplier/profile', ['preferred_language' => 'fr'])
            ->assertJsonValidationErrors('preferred_language');
    }
}
