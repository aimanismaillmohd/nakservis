<?php

namespace Tests\Feature;

use App\Models\Area;
use App\Models\User;
use App\Services\Otp\OtpSender;
use Illuminate\Foundation\Testing\RefreshDatabase;
use RuntimeException;
use Tests\TestCase;

class GoLiveCheckTest extends TestCase
{
    use RefreshDatabase;

    public function test_lists_what_is_missing_and_fails(): void
    {
        $this->artisan('nakservis:go-live-check')
            ->expectsOutputToContain('Login codes are sent by SMS (OTP_DRIVER=log): Choose an SMS provider')
            ->expectsOutputToContain('A real payment gateway is set (PAYMENT_DRIVER=test)')
            ->expectsOutputToContain('An active admin exists: Run php artisan nakservis:create-admin')
            ->assertExitCode(1);
    }

    public function test_passes_when_everything_is_set(): void
    {
        $this->app->detectEnvironment(fn () => 'production');
        config([
            'app.debug' => false, 'app.url' => 'https://api.nakservis.test',
            'services.otp.driver' => 'sms-provider', 'payments.driver' => 'gateway',
            'support.phone' => '+60123456789',
        ]);
        User::factory()->admin()->create();
        Area::factory()->create(['is_open' => true]);

        $this->artisan('nakservis:go-live-check')->expectsOutputToContain('Ready to go live')->assertExitCode(0);
    }

    public function test_login_codes_only_in_the_log_are_refused_in_production(): void
    {
        $this->app->detectEnvironment(fn () => 'production');
        config(['services.otp.driver' => 'log']);

        $this->expectException(RuntimeException::class);
        $this->app->make(OtpSender::class);
    }
}
