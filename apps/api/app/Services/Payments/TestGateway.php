<?php

namespace App\Services\Payments;

use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\URL;

/**
 * Local test payments: a page in this API where you choose "pay" or "fail". Never used in production.
 * Callbacks are signed with the app key, like a real provider's.
 */
class TestGateway implements PaymentGateway
{
    public function name(): string
    {
        return 'test';
    }

    public function startCheckout(Payment $payment): string
    {
        return URL::temporarySignedRoute(
            'payments.test-checkout',
            now()->addMinutes(config('payments.pending_minutes')),
            ['payment' => $payment->id],
        );
    }

    public function parseCallback(Request $request): GatewayResult
    {
        $data = $request->validate([
            'payment_id' => ['required', 'uuid'],
            'outcome' => ['required', 'in:paid,failed'],
            'reference' => ['nullable', 'string', 'max:120'],
            'signature' => ['required', 'string'],
        ]);
        if (! hash_equals(self::sign($data['payment_id'], $data['outcome'], $data['reference'] ?? ''), $data['signature'])) {
            throw new InvalidCallback('Bad signature.');
        }

        return new GatewayResult(
            $data['payment_id'],
            $data['outcome'] === 'paid',
            $data['reference'] ?? null,
            $data['outcome'] === 'failed' ? 'The payment was not completed.' : null,
        );
    }

    public static function sign(string $paymentId, string $outcome, string $reference): string
    {
        return hash_hmac('sha256', "{$paymentId}|{$outcome}|{$reference}", (string) config('app.key'));
    }
}
