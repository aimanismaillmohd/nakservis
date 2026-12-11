<?php

namespace Tests\Support;

use App\Services\Otp\OtpSender;

class FakeOtpSender implements OtpSender
{
    /** @var array<string, string> last code sent per phone */
    public array $sent = [];

    public function send(string $phone, string $code, int $expiresInMinutes): void
    {
        $this->sent[$phone] = $code;
    }
}
