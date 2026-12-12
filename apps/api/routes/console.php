<?php

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Models\Area;
use App\Models\User;
use App\Services\Booking\BookingMatcher;
use App\Services\Payments\PaymentService;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;

Artisan::command('nakservis:create-admin {email} {name}', function (string $email, string $name) {
    $email = strtolower($email);
    $password = $this->secret('Password (at least 12 characters)');
    $confirm = $this->secret('Confirm password');

    $validator = Validator::make(
        ['email' => $email, 'name' => $name, 'password' => $password, 'password_confirmation' => $confirm],
        [
            'email' => ['required', 'email', 'unique:users,email'],
            'name' => ['required', 'string', 'max:120'],
            'password' => ['required', 'string', 'min:12', 'confirmed'],
        ],
    );
    if ($validator->fails()) {
        foreach ($validator->errors()->all() as $error) {
            $this->error($error);
        }

        return 1;
    }

    User::create([
        'name' => $name,
        'email' => $email,
        'email_verified_at' => now(),
        'password' => $password,
        'role' => UserRole::Admin,
        'status' => UserStatus::Active,
    ]);
    $this->info("Admin {$email} created.");

    return 0;
})->purpose('Create an admin account (prompts for the password)');

Artisan::command('bookings:expire-invitations', function (BookingMatcher $matcher) {
    $count = $matcher->expireDue();
    $this->info("Expired {$count} invitation(s).");
})->purpose('Close supplier invitations past their time and invite the next supplier');

// Run `php artisan schedule:work` in development. Expiry also happens whenever bookings are read.
Schedule::command('bookings:expire-invitations')->everyMinute()->withoutOverlapping();

Artisan::command('payments:expire-stale', function (PaymentService $payments) {
    $this->info($payments->expireStale().' unfinished payment(s) given up.');
})->purpose('Give up checkouts left unfinished (ADR 0007).');

Schedule::command('payments:expire-stale')->everyFiveMinutes()->withoutOverlapping();

Artisan::command('nakservis:go-live-check', function () {
    $env = app()->environment();
    $checks = [
        // [ok, what, how to fix, blocking]
        [$env === 'production', "APP_ENV is production (now: {$env})", 'Set APP_ENV=production on the server.', true],
        [! config('app.debug'), 'APP_DEBUG is off', 'Set APP_DEBUG=false: debug pages show secrets.', true],
        [str_starts_with((string) config('app.url'), 'https://'), 'APP_URL uses https ('.config('app.url').')', 'Set APP_URL to your https:// address.', true],
        [filled(config('app.key')), 'APP_KEY is set', 'Run php artisan key:generate once, and keep the key safe.', true],
        [config('services.otp.driver') !== 'log', 'Login codes are sent by SMS (OTP_DRIVER='.config('services.otp.driver').')', 'Choose an SMS provider and add its OtpSender.', true],
        [config('payments.driver') !== 'test', 'A real payment gateway is set (PAYMENT_DRIVER='.config('payments.driver').')', 'Open a merchant account with FPX and Touch \'n Go and add its PaymentGateway (ADR 0007).', true],
        [User::where('role', UserRole::Admin)->where('status', UserStatus::Active)->exists(), 'An active admin exists', 'Run php artisan nakservis:create-admin you@example.com "Your Name".', true],
        [Area::where('is_open', true)->exists(), 'At least one district is open', 'Open districts on the admin Areas page.', true],
        [filled(config('support.phone')) || filled(config('support.email')), 'Support contact is set', 'Set SUPPORT_PHONE and/or SUPPORT_EMAIL for the Help screen.', false],
        [config('payments.commission_percent') > 0, 'Commission is '.config('payments.commission_percent').' %', 'Set PLATFORM_COMMISSION_PERCENT.', false],
    ];

    $blocking = 0;
    foreach ($checks as [$ok, $what, $fix, $required]) {
        if ($ok) {
            $this->line("  <info>✓</info> {$what}");

            continue;
        }
        $required ? $blocking++ : null;
        $this->line('  '.($required ? '<error>✗</error>' : '<comment>!</comment>')." {$what}: {$fix}");
    }
    $this->newLine();
    $blocking === 0
        ? $this->info('Ready to go live. Also make sure the scheduler runs every minute (see docs/DEPLOY.md).')
        : $this->error("{$blocking} thing(s) to fix before going live (see docs/DEPLOY.md).");

    return $blocking === 0 ? 0 : 1;
})->purpose('List what is still missing before NAKservis! can go live');
