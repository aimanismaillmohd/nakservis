<?php

use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\V1\Admin;
use App\Http\Controllers\Api\V1\Auth;
use App\Http\Controllers\Api\V1\Catalogue;
use App\Http\Controllers\Api\V1\Customer;
use App\Http\Controllers\Api\V1\Supplier;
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
    Route::get('categories', [Catalogue\CategoryController::class, 'index'])->name('categories.index');
    Route::get('categories/{slug}', [Catalogue\CategoryController::class, 'show'])->name('categories.show');
    Route::get('services', [Catalogue\ServiceController::class, 'index'])->name('services.index');

    Route::middleware('auth:sanctum')->group(function () {
        Route::middleware('role:customer,supplier,admin')->group(function () {
            Route::get('me', [Auth\SessionController::class, 'me'])->name('me');
            Route::post('auth/logout', [Auth\SessionController::class, 'logout'])->name('auth.logout');
        });

        Route::middleware('role:customer')->prefix('customer')->name('customer.')->group(function () {
            Route::get('profile', [Customer\ProfileController::class, 'show'])->name('profile.show');
            Route::put('profile', [Customer\ProfileController::class, 'update'])->name('profile.update');
        });

        Route::middleware('role:supplier')->prefix('supplier')->name('supplier.')->group(function () {
            Route::get('profile', [Supplier\ProfileController::class, 'show'])->name('profile.show');
            Route::put('profile', [Supplier\ProfileController::class, 'update'])->name('profile.update');
            Route::post('profile/submit', [Supplier\ProfileController::class, 'submit'])->name('profile.submit');
            Route::get('services', [Supplier\ServiceController::class, 'index'])->name('services.index');
            Route::put('services', [Supplier\ServiceController::class, 'update'])->name('services.update');
            Route::get('availability', [Supplier\AvailabilityController::class, 'index'])->name('availability.index');
            Route::put('availability', [Supplier\AvailabilityController::class, 'update'])->name('availability.update');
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
        });
    });
});
