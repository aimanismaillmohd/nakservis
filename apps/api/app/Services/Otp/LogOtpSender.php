<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Development driver: writes the code to the application log instead of sending an SMS.
 * Refuses to run in production so codes can never leak into production logs.
 */
class LogOtpSender implements OtpSender
{
    public function send(string $phone, string $code, int $expiresInMinutes): void
    {
        if (app()->isProduction()) {
            throw new RuntimeException('The log OTP driver cannot be used in production. Configure an SMS provider.');
        }

        Log::info("[OTP] {$phone}: {$code} (expires in {$expiresInMinutes} min)");
    }
}
