<?php

namespace App\Providers;

use App\Services\Otp\LogOtpSender;
use App\Services\Otp\OtpSender;
use App\Services\Payments\PaymentGateway;
use App\Services\Payments\TestGateway;
use App\Support\PhoneNumber;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;
use RuntimeException;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // In-app payment provider (ADR 0007). The test page is never allowed in production.
        $this->app->singleton(PaymentGateway::class, function ($app) {
            $driver = config('payments.driver');
            if ($driver === 'test') {
                if ($app->isProduction()) {
                    throw new RuntimeException('PAYMENT_DRIVER=test must not be used in production.');
                }

                return new TestGateway;
            }
            throw new RuntimeException("Unknown PAYMENT_DRIVER '{$driver}'. Add a PaymentGateway for your provider (ADR 0007).");
        });
        $this->app->bind(OtpSender::class, function () {
            // Codes only in the log would lock everyone out of a live app: an SMS provider is required there.
            if (config('services.otp.driver') === 'log' && $this->app->environment('production')) {
                throw new RuntimeException('OTP_DRIVER=log must not be used in production. Add an SMS provider.');
            }

            return match (config('services.otp.driver')) {
                'log' => new LogOtpSender,
                default => throw new InvalidArgumentException('Unknown OTP driver: '.config('services.otp.driver')),
            };
        });
    }

    public function boot(): void
    {
        // Per phone number and per IP, so one attacker cannot spray codes or guesses.
        RateLimiter::for('otp', function (Request $request) {
            $phone = PhoneNumber::normalize($request->input('phone')) ?? 'invalid';

            return [
                Limit::perHour(10)->by('otp-phone:'.$phone),
                Limit::perMinute(10)->by('otp-ip:'.$request->ip()),
            ];
        });

        RateLimiter::for('bookings', fn (Request $request) => [
            Limit::perHour(10)->by('bookings:'.$request->user()?->id),
        ]);

        RateLimiter::for('admin-login', fn (Request $request) => [
            Limit::perMinute(5)->by('admin-login:'.strtolower((string) $request->input('email')).'|'.$request->ip()),
        ]);
    }
}
