<?php

namespace Tests\Feature\Booking;

use App\Models\Area;
use App\Models\AuditLog;
use App\Models\User;
use Database\Seeders\AreaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AreaTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_list_shows_active_areas_by_state(): void
    {
        $this->seed(AreaSeeder::class);
        Area::where('slug', 'selangor-klang')->update(['is_active' => false]);

        $response = $this->getJson('/api/v1/areas')->assertOk();

        $names = collect($response->json('data'))->pluck('name');
        $this->assertContains('Cheras', $names);
        $this->assertNotContains('Klang', $names);
        $this->assertSame('Kuala Lumpur', $response->json('data.0.state'));
        $this->assertArrayNotHasKey('is_active', $response->json('data.0'));
    }

    public function test_supplier_replaces_areas_covered(): void
    {
        $supplier = User::factory()->supplier()->create();
        $supplier->supplierProfile()->create([]);
        [$a, $b] = Area::factory()->count(2)->create();
        $inactive = Area::factory()->create(['is_active' => false]);

        $this->actingAs($supplier)->putJson('/api/v1/supplier/areas', ['area_ids' => [$a->id, $b->id]])
            ->assertOk()->assertJsonCount(2, 'data');
        $this->actingAs($supplier)->putJson('/api/v1/supplier/areas', ['area_ids' => [$inactive->id]])
            ->assertJsonValidationErrors('area_ids.0');
        $this->actingAs($supplier)->getJson('/api/v1/supplier/profile')->assertJsonCount(2, 'data.areas');
    }

    public function test_admin_adds_and_deactivates_areas(): void
    {
        $admin = User::factory()->admin()->create();

        $id = $this->actingAs($admin)->postJson('/api/v1/admin/areas', ['state' => 'Johor', 'name' => 'Johor Bahru'])
            ->assertCreated()->assertJsonPath('data.slug', 'johor-johor-bahru')->json('data.id');
        $this->actingAs($admin)->postJson('/api/v1/admin/areas', ['state' => 'Johor', 'name' => 'Johor Bahru'])
            ->assertJsonValidationErrors('name');

        $this->actingAs($admin)->patchJson("/api/v1/admin/areas/{$id}", ['is_active' => false])
            ->assertOk()->assertJsonPath('data.is_active', false);
        $this->assertSame(2, AuditLog::where('action', 'like', 'area.%')->count());

        $customer = User::factory()->customer()->create();
        $this->actingAs($customer)->postJson('/api/v1/admin/areas', ['state' => 'X', 'name' => 'Y'])->assertForbidden();
    }
}
