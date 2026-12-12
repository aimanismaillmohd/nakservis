<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\Payments\InvalidCallback;
use App\Services\Payments\PaymentGateway;
use App\Services\Payments\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Server-to-server notifications from the payment provider (ADR 0007). Public, but signed by the provider. */
class PaymentCallbackController extends Controller
{
    /** POST /api/v1/payments/callback/{provider} */
    public function __invoke(Request $request, string $provider, PaymentGateway $gateway, PaymentService $payments): JsonResponse
    {
        abort_unless($provider === $gateway->name(), 404);
        try {
            $result = $gateway->parseCallback($request);
        } catch (InvalidCallback) {
            return response()->json(['message' => 'Invalid notification.'], 400);
        }
        $payments->settle($result);

        return response()->json(['ok' => true]);
    }
}
