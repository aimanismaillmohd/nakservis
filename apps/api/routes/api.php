<?php

use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\V1\Admin;
use App\Http\Controllers\Api\V1\Auth;
use App\Http\Controllers\Api\V1\Catalogue;
use App\Http\Controllers\Api\V1\Customer;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PaymentCallbackController;
use App\Http\Controllers\Api\V1\Supplier;
use App\Http\Controllers\Api\V1\SupportController;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class)->name('health');

Route::prefix('v1')->name('v1.')->group(function () {
    // Authentication
    Route::middleware('throttle:otp')->group(function () {
        Route::post('auth/otp/request', [Auth\OtpController::class, 'request'])->name('auth.otp.request');
        Route::post('auth/otp/verify', [Auth\OtpController::class, 'verify'])->name('auth.otp.verify');
    });
    Route::post('auth/admin/login', Auth\AdminLoginController::class)
        ->middleware('throttle:admin-login')->name('auth.admin.login');

    // Public catalogue
    Route::get('support', SupportController::class)->name('support');
    Route::get('categories', [Catalogue\CategoryController::class, 'index'])->name('categories.index');
    Route::get('categories/{slug}', [Catalogue\CategoryController::class, 'show'])->name('categories.show');
    Route::get('services', [Catalogue\ServiceController::class, 'index'])->name('services.index');
    Route::get('areas', [Catalogue\AreaController::class, 'index'])->name('areas.index');

    // Payment provider notifications: no user, checked by the provider's signature.
    Route::post('payments/callback/{provider}', PaymentCallbackController::class)
        ->middleware('throttle:120,1')->name('payments.callback');

    Route::middleware('auth:sanctum')->group(function () {
        Route::middleware('role:customer,supplier,admin')->group(function () {
            Route::get('me', [Auth\SessionController::class, 'me'])->name('me');
            Route::post('auth/logout', [Auth\SessionController::class, 'logout'])->name('auth.logout');
            Route::get('notifications', [NotificationController::class, 'index'])->name('notifications.index');
            Route::get('notifications/unread-count', [NotificationController::class, 'unreadCount'])->name('notifications.unread');
            Route::post('notifications/read-all', [NotificationController::class, 'readAll'])->name('notifications.read-all');
            Route::post('notifications/{id}/read', [NotificationController::class, 'read'])->whereUuid('id')->name('notifications.read');
        });

        Route::middleware('role:customer')->prefix('customer')->name('customer.')->group(function () {
            Route::get('profile', [Customer\ProfileController::class, 'show'])->name('profile.show');
            Route::put('profile', [Customer\ProfileController::class, 'update'])->name('profile.update');
            Route::get('bookings', [Customer\BookingController::class, 'index'])->name('bookings.index');
            Route::post('bookings', [Customer\BookingController::class, 'store'])
                ->middleware('throttle:bookings')->name('bookings.store');
            Route::get('bookings/{booking}', [Customer\BookingController::class, 'show'])->name('bookings.show');
            Route::post('bookings/{booking}/cancel', [Customer\BookingController::class, 'cancel'])->name('bookings.cancel');
            Route::post('bookings/{booking}/quotations/{quotation}/pay', [Customer\JobController::class, 'pay'])
                ->middleware('throttle:20,1')->name('quotations.pay');
            Route::post('bookings/{booking}/quotations/{quotation}/decline', [Customer\JobController::class, 'decline'])->name('quotations.decline');
            Route::post('bookings/{booking}/review', [Customer\JobController::class, 'review'])->name('bookings.review');
        });

        Route::middleware('role:supplier')->prefix('supplier')->name('supplier.')->group(function () {
            Route::get('profile', [Supplier\ProfileController::class, 'show'])->name('profile.show');
            Route::put('profile', [Supplier\ProfileController::class, 'update'])->name('profile.update');
            Route::post('profile/submit', [Supplier\ProfileController::class, 'submit'])->name('profile.submit');
            Route::get('services', [Supplier\ServiceController::class, 'index'])->name('services.index');
            Route::put('services', [Supplier\ServiceController::class, 'update'])->name('services.update');
            Route::get('availability', [Supplier\AvailabilityController::class, 'index'])->name('availability.index');
            Route::put('availability', [Supplier\AvailabilityController::class, 'update'])->name('availability.update');
            Route::get('areas', [Supplier\AreaController::class, 'index'])->name('areas.index');
            Route::put('areas', [Supplier\AreaController::class, 'update'])->name('areas.update');
            Route::get('invitations', [Supplier\InvitationController::class, 'index'])->name('invitations.index');
            Route::get('invitations/{invitation}', [Supplier\InvitationController::class, 'show'])->name('invitations.show');
            Route::post('invitations/{invitation}/accept', [Supplier\InvitationController::class, 'accept'])->name('invitations.accept');
            Route::post('invitations/{invitation}/decline', [Supplier\InvitationController::class, 'decline'])->name('invitations.decline');
            Route::get('jobs', [Supplier\JobController::class, 'index'])->name('jobs.index');
            Route::get('jobs/{booking}', [Supplier\JobController::class, 'show'])->name('jobs.show');
            Route::post('jobs/{booking}/quotations', [Supplier\JobController::class, 'quote'])->name('jobs.quote');
            Route::post('jobs/{booking}/start', [Supplier\JobController::class, 'start'])->name('jobs.start');
            Route::post('jobs/{booking}/complete', [Supplier\JobController::class, 'complete'])->name('jobs.complete');
            Route::get('bank-account', [Supplier\BankAccountController::class, 'show'])->name('bank.show');
            Route::put('bank-account', [Supplier\BankAccountController::class, 'update'])->name('bank.update');
            Route::get('earnings', Supplier\EarningsController::class)->name('earnings');
        });

        Route::middleware('role:admin')->prefix('admin')->name('admin.')->group(function () {
            Route::get('users', [Admin\UserController::class, 'index'])->name('users.index');
            Route::patch('users/{user}/status', [Admin\UserController::class, 'updateStatus'])->name('users.status');

            Route::get('suppliers', [Admin\SupplierVerificationController::class, 'index'])->name('suppliers.index');
            Route::get('suppliers/{supplier}', [Admin\SupplierVerificationController::class, 'show'])->name('suppliers.show');
            Route::post('suppliers/{supplier}/approve', [Admin\SupplierVerificationController::class, 'approve'])->name('suppliers.approve');
            Route::post('suppliers/{supplier}/reject', [Admin\SupplierVerificationController::class, 'reject'])->name('suppliers.reject');

            Route::get('categories', [Admin\CategoryController::class, 'index'])->name('categories.index');
            Route::post('categories', [Admin\CategoryController::class, 'store'])->name('categories.store');
            Route::patch('categories/{category}', [Admin\CategoryController::class, 'update'])->name('categories.update');

            Route::post('services', [Admin\ServiceController::class, 'store'])->name('services.store');
            Route::patch('services/{service}', [Admin\ServiceController::class, 'update'])->name('services.update');

            Route::get('areas', [Admin\AreaController::class, 'index'])->name('areas.index');
            Route::post('areas', [Admin\AreaController::class, 'store'])->name('areas.store');
            Route::patch('areas/{area}', [Admin\AreaController::class, 'update'])->name('areas.update');

            Route::get('bookings', [Admin\BookingController::class, 'index'])->name('bookings.index');
            Route::get('bookings/{booking}', [Admin\BookingController::class, 'show'])->name('bookings.show');
            Route::post('bookings/{booking}/cancel', [Admin\BookingController::class, 'cancel'])->name('bookings.cancel');
            Route::get('payouts', [Admin\MoneyController::class, 'payouts'])->name('payouts.index');
            Route::post('payouts/{payout}/paid', [Admin\MoneyController::class, 'payoutPaid'])->name('payouts.paid');
            Route::get('payments', [Admin\MoneyController::class, 'payments'])->name('payments.index');
            Route::post('payments/{payment}/refunded', [Admin\MoneyController::class, 'refunded'])->name('payments.refunded');
        });
    });
});
