<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminLoginTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_logs_in_with_email_and_password(): void
    {
        $admin = User::factory()->admin()->create();

        $this->postJson('/api/v1/auth/admin/login', ['email' => $admin->email, 'password' => 'password', 'device_name' => 'dashboard'])
            ->assertOk()->assertJsonPath('user.role', 'admin')->assertJsonStructure(['token']);

        $this->assertTrue($admin->tokens()->sole()->expires_at->between(now()->addHours(7), now()->addHours(9)));
    }

    public function test_wrong_password_is_rejected(): void
    {
        $admin = User::factory()->admin()->create();

        $this->postJson('/api/v1/auth/admin/login', ['email' => $admin->email, 'password' => 'nope', 'device_name' => 'dashboard'])
            ->assertUnprocessable();
    }

    public function test_non_admin_cannot_use_admin_login(): void
    {
        User::factory()->create(['email' => 'cust@example.com', 'password' => 'password']);

        $this->postJson('/api/v1/auth/admin/login', ['email' => 'cust@example.com', 'password' => 'password', 'device_name' => 'x'])
            ->assertUnprocessable();
    }

    public function test_role_middleware_blocks_other_roles_and_suspended_users(): void
    {
        $customer = User::factory()->create();
        $this->actingAs($customer)->getJson('/api/v1/admin/users')->assertForbidden();
        $this->actingAs($customer)->getJson('/api/v1/supplier/profile')->assertForbidden();

        $suspended = User::factory()->suspended()->create();
        $this->actingAs($suspended)->getJson('/api/v1/me')->assertForbidden();
    }

    public function test_missing_token_returns_401_even_without_json_accept_header(): void
    {
        $this->get('/api/v1/me')->assertUnauthorized()->assertJson(['message' => 'Unauthenticated.']);
    }
}
