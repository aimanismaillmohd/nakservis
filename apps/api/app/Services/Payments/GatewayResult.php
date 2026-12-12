<?php

namespace App\Services\Payments;

/** What a payment provider told us about one payment. */
final readonly class GatewayResult
{
    public function __construct(
        public string $paymentId,
        public bool $paid,
        public ?string $providerRef = null,
        public ?string $failureReason = null,
    ) {}
}
