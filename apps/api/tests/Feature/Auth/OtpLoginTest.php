<?php

namespace Tests\Feature\Auth;

use App\Models\OtpCode;
use App\Models\User;
use App\Services\Otp\OtpSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Support\FakeOtpSender;
use Tests\TestCase;

class OtpLoginTest extends TestCase
{
    use RefreshDatabase;

    private FakeOtpSender $sms;

    protected function setUp(): void
    {
        parent::setUp();
        $this->sms = new FakeOtpSender;
        $this->app->instance(OtpSender::class, $this->sms);
    }

    private function requestCode(string $phone = '012-345 6789'): string
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => $phone])->assertStatus(202);

        return $this->sms->sent['+60123456789'];
    }

    private function verify(string $code, string $role = 'customer', string $phone = '0123456789')
    {
        return $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => $phone, 'code' => $code, 'role' => $role, 'device_name' => 'test-phone',
        ]);
    }

    public function test_new_customer_signs_up_with_otp(): void
    {
        $code = $this->requestCode();

        $this->verify($code)
            ->assertCreated()
            ->assertJsonPath('is_new', true)
            ->assertJsonPath('user.role', 'customer')
            ->assertJsonPath('user.phone', '+60123456789')
            ->assertJsonPath('user.customer_profile.is_complete', false)
            ->assertJsonStructure(['token']);

        $this->assertDatabaseCount('customer_profiles', 1);
        $this->assertDatabaseMissing('otp_codes', ['code_hash' => $code]); // never stored in plain text
    }

    public function test_new_supplier_gets_a_draft_profile(): void
    {
        $this->verify($this->requestCode(), 'supplier')
            ->assertCreated()
            ->assertJsonPath('user.supplier_profile.verification_status', 'draft');
    }

    public function test_existing_user_logs_in(): void
    {
        User::factory()->create(['phone' => '+60123456789']);

        $this->verify($this->requestCode())->assertOk()->assertJsonPath('is_new', false);
        $this->assertDatabaseCount('users', 1);
    }

    public function test_wrong_code_is_rejected(): void
    {
        $code = $this->requestCode();
        $wrong = $code === '000000' ? '111111' : '000000';

        $this->verify($wrong)->assertUnprocessable()->assertJsonValidationErrors('code');
    }

    public function test_code_works_only_once(): void
    {
        $code = $this->requestCode();
        $this->verify($code)->assertCreated();
        $this->verify($code)->assertUnprocessable();
    }

    public function test_code_is_locked_after_too_many_wrong_attempts(): void
    {
        $code = $this->requestCode();
        $wrong = $code === '000000' ? '111111' : '000000';
        for ($i = 0; $i < 5; $i++) {
            $this->verify($wrong)->assertUnprocessable();
        }

        $this->verify($code)->assertUnprocessable();
    }

    public function test_expired_code_is_rejected(): void
    {
        $code = $this->requestCode();
        $this->travel(6)->minutes();

        $this->verify($code)->assertUnprocessable();
    }

    public function test_resend_is_blocked_during_cooldown(): void
    {
        $this->requestCode();

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '0123456789'])
            ->assertStatus(429)->assertHeader('Retry-After');
    }

    public function test_new_code_replaces_the_old_one(): void
    {
        $old = $this->requestCode();
        $this->travel(61)->seconds();
        $new = $this->requestCode();

        if ($old !== $new) {
            $this->verify($old)->assertUnprocessable();
        }
        $this->verify($new)->assertCreated();
        $this->assertSame(2, OtpCode::count());
    }

    public function test_phone_registered_with_another_role_is_refused(): void
    {
        User::factory()->supplier()->create(['phone' => '+60123456789']);

        $this->verify($this->requestCode(), 'customer')->assertStatus(409);
    }

    public function test_suspended_account_cannot_log_in(): void
    {
        User::factory()->suspended()->create(['phone' => '+60123456789']);

        $this->verify($this->requestCode())->assertForbidden();
    }

    public function test_invalid_phone_number_is_rejected(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '03-1234 5678'])
            ->assertUnprocessable()->assertJsonValidationErrors('phone');
    }

    public function test_admin_role_cannot_be_requested_through_otp(): void
    {
        $this->verify($this->requestCode(), 'admin')->assertUnprocessable()->assertJsonValidationErrors('role');
    }

    public function test_me_and_logout(): void
    {
        $token = $this->verify($this->requestCode())->json('token');

        $this->withToken($token)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.role', 'customer');
        $this->withToken($token)->postJson('/api/v1/auth/logout')->assertNoContent();

        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/v1/me')->assertUnauthorized();
    }
}
