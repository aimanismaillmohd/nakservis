<?php

namespace App\Services\Payments;

use App\Models\Payment;
use Illuminate\Http\Request;

/**
 * A payment provider offering FPX and Touch 'n Go eWallet. To go live, add a class for the chosen provider
 * and select it with PAYMENT_DRIVER (ADR 0007).
 */
interface PaymentGateway
{
    /** Short name stored on payments, e.g. `test`. */
    public function name(): string;

    /** Creates the provider's checkout for this payment and returns the page the customer opens. */
    public function startCheckout(Payment $payment): string;

    /**
     * Reads a server-to-server notification from the provider. Must check the provider's signature and throw
     * InvalidCallback if it does not match.
     */
    public function parseCallback(Request $request): GatewayResult;
}
