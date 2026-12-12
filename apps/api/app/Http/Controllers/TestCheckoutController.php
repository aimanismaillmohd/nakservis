<?php

namespace App\Http\Controllers;

use App\Enums\PaymentStatus;
use App\Models\Payment;
use App\Services\Payments\GatewayResult;
use App\Services\Payments\PaymentGateway;
use App\Services\Payments\PaymentService;
use App\Services\Payments\TestGateway;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\View\View;

/** The local test payment page (PAYMENT_DRIVER=test, never in production). Stands in for FPX and Touch 'n Go. */
class TestCheckoutController extends Controller
{
    public function show(Payment $payment, PaymentGateway $gateway): View
    {
        abort_unless($gateway instanceof TestGateway, 404);

        return view('payments.test-checkout', [
            'payment' => $payment->load('booking'),
            'methodLabel' => config('payments.methods')[$payment->method] ?? $payment->method,
            'done' => $payment->status !== PaymentStatus::Pending,
        ]);
    }

    public function complete(Request $request, Payment $payment, PaymentGateway $gateway, PaymentService $payments): View
    {
        abort_unless($gateway instanceof TestGateway, 404);
        $outcome = $request->validate(['outcome' => ['required', 'in:paid,failed']])['outcome'];
        $payment = $payments->settle(new GatewayResult(
            $payment->id,
            $outcome === 'paid',
            $outcome === 'paid' ? 'TEST-'.Str::upper(Str::random(10)) : null,
            $outcome === 'failed' ? 'You cancelled the test payment.' : null,
        ));

        return view('payments.test-checkout', [
            'payment' => $payment->load('booking'),
            'methodLabel' => config('payments.methods')[$payment->method] ?? $payment->method,
            'done' => true,
        ]);
    }
}
