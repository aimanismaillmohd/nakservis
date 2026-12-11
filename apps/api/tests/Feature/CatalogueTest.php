<?php

namespace Tests\Feature;

use App\Models\Service;
use App\Models\ServiceCategory;
use App\Models\User;
use Database\Seeders\CatalogueSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CatalogueTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_catalogue_lists_active_categories_in_order(): void
    {
        $this->seed(CatalogueSeeder::class);
        ServiceCategory::where('slug', 'pest-control')->update(['is_active' => false]);

        $this->getJson('/api/v1/categories')
            ->assertOk()->assertJsonCount(5, 'data')
            ->assertJsonPath('data.0.slug', 'aircond')
            ->assertJsonPath('data.0.services_count', 5)
            ->assertJsonMissingPath('data.0.is_active');

        $this->getJson('/api/v1/categories/pest-control')->assertNotFound();
    }

    public function test_category_detail_hides_inactive_services(): void
    {
        $category = ServiceCategory::factory()->create(['slug' => 'aircond']);
        Service::factory()->for($category, 'category')->create(['name' => 'Chemical wash']);
        Service::factory()->for($category, 'category')->create(['is_active' => false]);

        $this->getJson('/api/v1/categories/aircond')->assertOk()->assertJsonCount(1, 'data.services');
    }

    public function test_services_can_be_filtered_and_searched(): void
    {
        $this->seed(CatalogueSeeder::class);

        $this->getJson('/api/v1/services?category=plumbing')->assertOk()->assertJsonCount(5, 'data');
        $this->getJson('/api/v1/services?q=chemical')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.category.slug', 'aircond');
    }

    public function test_seeder_can_run_twice(): void
    {
        $this->seed(CatalogueSeeder::class);
        $this->seed(CatalogueSeeder::class);

        $this->assertSame(6, ServiceCategory::count());
        $this->assertSame(28, Service::count());
    }

    public function test_admin_manages_categories_and_services(): void
    {
        $admin = User::factory()->admin()->create();

        $id = $this->actingAs($admin)->postJson('/api/v1/admin/categories', ['name' => 'Gardening'])
            ->assertCreated()->assertJsonPath('data.slug', 'gardening')->json('data.id');
        $this->actingAs($admin)->postJson('/api/v1/admin/categories', ['name' => 'Gardening'])
            ->assertJsonValidationErrors('slug');

        $this->actingAs($admin)->postJson('/api/v1/admin/services', ['service_category_id' => $id, 'name' => 'Grass cutting'])
            ->assertCreated()->assertJsonPath('data.slug', 'grass-cutting');

        $this->actingAs($admin)->patchJson("/api/v1/admin/categories/{$id}", ['is_active' => false])
            ->assertOk()->assertJsonPath('data.is_active', false);
        $this->assertDatabaseHas('audit_logs', ['action' => 'category.updated']);
    }

    public function test_non_admin_cannot_manage_catalogue(): void
    {
        $this->actingAs(User::factory()->supplier()->create())
            ->postJson('/api/v1/admin/categories', ['name' => 'X'])->assertForbidden();
    }
}
