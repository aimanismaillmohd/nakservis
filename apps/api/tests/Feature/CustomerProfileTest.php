<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CustomerProfileTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_completes_profile(): void
    {
        $user = User::factory()->create(['name' => null]);

        $this->actingAs($user)->putJson('/api/v1/customer/profile', [
            'full_name' => 'Aiman Ismail', 'email' => 'aiman@example.com', 'preferred_language' => 'en',
        ])->assertOk()->assertJsonPath('data.is_complete', true)->assertJsonPath('data.preferred_language', 'en');

        $this->assertSame('Aiman Ismail', $user->fresh()->name);
    }

    public function test_full_name_is_required(): void
    {
        $this->actingAs(User::factory()->create())
            ->putJson('/api/v1/customer/profile', [])->assertJsonValidationErrors('full_name');
    }

    public function test_supplier_cannot_use_customer_profile(): void
    {
        $this->actingAs(User::factory()->supplier()->create())
            ->getJson('/api/v1/customer/profile')->assertForbidden();
    }
}
