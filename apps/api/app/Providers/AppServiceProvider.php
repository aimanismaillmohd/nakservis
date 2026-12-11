<?php

namespace App\Providers;

use App\Services\Otp\LogOtpSender;
use App\Services\Otp\OtpSender;
use App\Support\PhoneNumber;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(OtpSender::class, function () {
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
