<?php

namespace Tests\Feature\Booking;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\AuditLog;
use App\Models\Booking;
use App\Models\CustomerProfile;
use App\Models\Service;
use App\Models\ServiceCategory;
use App\Models\User;
use Database\Seeders\AreaSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AreaTest extends TestCase
{
    use RefreshDatabase;

    public function test_seeder_lists_every_malaysian_district_with_the_klang_valley_open(): void
    {
        $this->seed(AreaSeeder::class);

        $this->assertSame(161, Area::count());
        $this->assertSame(16, Area::distinct()->count('state'));
        $this->assertSame(9, Area::where('state', 'Selangor')->count());
        $this->assertEqualsCanonicalizing(AreaSeeder::OPEN_AT_LAUNCH, Area::where('is_open', true)->pluck('slug')->all());

        // Running it again keeps an admin's choice.
        Area::where('slug', 'johor-johor-bahru')->update(['is_open' => true]);
        Area::where('slug', 'kuala-lumpur')->update(['is_open' => false]);
        $this->seed(AreaSeeder::class);
        $this->assertSame(161, Area::count());
        $this->assertTrue(Area::where('slug', 'johor-johor-bahru')->value('is_open'));
        $this->assertFalse(Area::where('slug', 'kuala-lumpur')->value('is_open'));
    }

    public function test_public_list_shows_open_and_coming_soon_districts_but_not_hidden_ones(): void
    {
        $this->seed(AreaSeeder::class);
        Area::where('slug', 'sabah-kudat')->update(['is_active' => false]);

        $data = collect($this->getJson('/api/v1/areas')->assertOk()->json('data'));

        $this->assertCount(160, $data);
        $this->assertNotContains('Kudat', $data->pluck('name'));
        $this->assertSame('Johor', $data->first()['state']);
        $this->assertTrue($data->firstWhere('slug', 'selangor-petaling')['is_open']);
        $this->assertFalse($data->firstWhere('slug', 'johor-johor-bahru')['is_open']);
        $this->assertArrayNotHasKey('is_active', $data->first());
        $this->assertArrayNotHasKey('approved_suppliers_count', $data->first());
    }

    public function test_upgrading_moves_sprint_2_areas_suppliers_and_bookings_to_their_district(): void
    {
        // Rebuild the Sprint 2 state: no is_open column yet, Klang Valley areas in use.
        Schema::table('areas', fn ($t) => $t->dropColumn('is_open'));
        $cheras = $this->legacyArea('Kuala Lumpur', 'Cheras', 'kuala-lumpur-cheras');
        $setapak = $this->legacyArea('Kuala Lumpur', 'Setapak', 'kuala-lumpur-setapak');
        $kajang = $this->legacyArea('Selangor', 'Kajang', 'selangor-kajang');
        $klang = $this->legacyArea('Selangor', 'Klang', 'selangor-klang');

        $supplier = User::factory()->supplier()->create();
        $profile = $supplier->supplierProfile()->create([]);
        foreach ([$cheras, $setapak, $kajang, $klang] as $id) {
            DB::table('supplier_areas')->insert(['id' => (string) str()->uuid(), 'supplier_profile_id' => $profile->id, 'area_id' => $id, 'created_at' => now(), 'updated_at' => now()]);
        }
        $customer = User::factory()->customer()->create();
        $service = Service::create(['service_category_id' => ServiceCategory::create(['name' => 'Aircond', 'slug' => 'aircond'])->id, 'name' => 'Wash', 'slug' => 'wash']);
        $booking = Booking::create(['customer_id' => $customer->id, 'service_id' => $service->id, 'area_id' => $cheras, 'address' => 'x', 'preferred_date' => '2026-12-20']);

        $migration = require database_path('migrations/2026_12_12_100000_add_is_open_to_areas_table.php');
        $migration->up();

        $this->assertSame(161, Area::count());
        $this->assertSame('kuala-lumpur', $booking->fresh()->area->slug);
        $this->assertEqualsCanonicalizing(
            ['kuala-lumpur', 'selangor-hulu-langat', 'selangor-klang'],
            $profile->areas()->pluck('slug')->all(),
        );
        $this->assertSame($klang, Area::where('slug', 'selangor-klang')->value('id'));
        $this->assertTrue(Area::where('slug', 'selangor-klang')->value('is_open'));
    }

    public function test_customer_cannot_book_a_district_that_is_not_open(): void
    {
        $this->travelTo(now('Asia/Kuala_Lumpur')->setDate(2026, 12, 10)->setTime(10, 0));
        $area = Area::factory()->notOpen()->create(['state' => 'Johor', 'name' => 'Muar']);
        $service = Service::create(['service_category_id' => ServiceCategory::create(['name' => 'Aircond', 'slug' => 'aircond'])->id, 'name' => 'Wash', 'slug' => 'wash']);
        $customer = User::factory()->customer()->create();
        CustomerProfile::create(['user_id' => $customer->id, 'full_name' => 'Siti']);

        $this->actingAs($customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $service->id, 'area_id' => $area->id, 'address' => 'No. 1', 'preferred_date' => '2026-12-12',
        ])->assertJsonValidationErrors(['area_id' => 'coming soon to Muar']);
        $this->assertSame(0, Booking::count());
    }

    public function test_supplier_may_cover_districts_that_are_not_open_yet(): void
    {
        $supplier = User::factory()->supplier()->create();
        $supplier->supplierProfile()->create([]);
        $open = Area::factory()->create();
        $comingSoon = Area::factory()->notOpen()->create();
        $hidden = Area::factory()->create(['is_active' => false]);

        $this->actingAs($supplier)->putJson('/api/v1/supplier/areas', ['area_ids' => [$open->id, $comingSoon->id]])
            ->assertOk()->assertJsonCount(2, 'data');
        $this->actingAs($supplier)->putJson('/api/v1/supplier/areas', ['area_ids' => [$hidden->id]])
            ->assertJsonValidationErrors('area_ids.0');
        $this->actingAs($supplier)->getJson('/api/v1/supplier/profile')->assertJsonCount(2, 'data.areas');
    }

    public function test_admin_opens_and_closes_districts_and_sees_supplier_counts(): void
    {
        $admin = User::factory()->admin()->create();
        $area = Area::factory()->notOpen()->create();
        foreach ([VerificationStatus::Approved, VerificationStatus::Approved, VerificationStatus::Pending] as $status) {
            $profile = User::factory()->supplier()->create()->supplierProfile()->create([]);
            $profile->forceFill(['verification_status' => $status])->save();
            $profile->areas()->attach($area);
        }

        $listed = collect($this->actingAs($admin)->getJson('/api/v1/admin/areas')->assertOk()->json('data'))->firstWhere('id', $area->id);
        $this->assertSame(2, $listed['approved_suppliers_count']);
        $this->assertFalse($listed['is_open']);

        $this->actingAs($admin)->patchJson("/api/v1/admin/areas/{$area->id}", ['is_open' => true])
            ->assertOk()->assertJsonPath('data.is_open', true);
        $this->actingAs($admin)->patchJson("/api/v1/admin/areas/{$area->id}", ['is_open' => false])
            ->assertOk()->assertJsonPath('data.is_open', false);
        $this->assertSame(['area.opened', 'area.closed'], AuditLog::orderBy('created_at')->orderBy('id')->pluck('action')->all());

        $customer = User::factory()->customer()->create();
        $this->actingAs($customer)->patchJson("/api/v1/admin/areas/{$area->id}", ['is_open' => true])->assertForbidden();
    }

    public function test_admin_adds_a_district_that_starts_not_open(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->postJson('/api/v1/admin/areas', ['state' => 'Sarawak', 'name' => 'Sri Aman'])
            ->assertCreated()->assertJsonPath('data.slug', 'sarawak-sri-aman')->assertJsonPath('data.is_open', false);
        $this->actingAs($admin)->postJson('/api/v1/admin/areas', ['state' => 'Sarawak', 'name' => 'Sri Aman'])
            ->assertJsonValidationErrors('name');
        $this->assertSame(1, AuditLog::where('action', 'area.created')->count());
    }

    private function legacyArea(string $state, string $name, string $slug): string
    {
        $id = (string) str()->uuid();
        DB::table('areas')->insert(['id' => $id, 'state' => $state, 'name' => $name, 'slug' => $slug, 'sort_order' => 1, 'is_active' => true, 'created_at' => now(), 'updated_at' => now()]);

        return $id;
    }
}
