<?php

use App\Enums\UserRole;
use App\Enums\UserStatus;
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
