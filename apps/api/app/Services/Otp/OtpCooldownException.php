<?php

namespace App\Services\Otp;

use RuntimeException;

class OtpCooldownException extends RuntimeException
{
    public function __construct(public readonly int $retryAfterSeconds)
    {
        parent::__construct("Please wait {$retryAfterSeconds} seconds before requesting another code.");
    }
}
