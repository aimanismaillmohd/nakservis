<?php

use App\Http\Controllers\TestCheckoutController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Local test payment page (PAYMENT_DRIVER=test only; the controller refuses otherwise). Signed links expire.
Route::middleware('signed')->group(function () {
    Route::get('payments/test-checkout/{payment}', [TestCheckoutController::class, 'show'])->name('payments.test-checkout');
    Route::post('payments/test-checkout/{payment}', [TestCheckoutController::class, 'complete'])->name('payments.test-checkout.complete');
});
