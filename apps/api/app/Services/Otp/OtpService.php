<?php

namespace App\Services\Otp;

use App\Models\OtpCode;
use Illuminate\Support\Facades\DB;

class OtpService
{
    public function __construct(private readonly OtpSender $sender) {}

    /**
     * Create and send a new code. Any earlier unused code for this phone stops working.
     *
     * @throws OtpCooldownException when a code was sent too recently
     */
    public function issue(string $phone, ?string $ip = null, string $purpose = 'login'): OtpCode
    {
        $config = config('services.otp');

        $latest = OtpCode::where('phone', $phone)->where('purpose', $purpose)->latest()->first();
        if ($latest) {
            $wait = (int) ceil($config['resend_cooldown_seconds'] - $latest->created_at->diffInSeconds(now()));
            if ($wait > 0) {
                throw new OtpCooldownException($wait);
            }
        }

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $otp = DB::transaction(function () use ($phone, $purpose, $code, $config, $ip) {
            OtpCode::where('phone', $phone)->where('purpose', $purpose)
                ->whereNull('consumed_at')->where('expires_at', '>', now())
                ->update(['expires_at' => now()]);

            return OtpCode::create([
                'phone' => $phone,
                'purpose' => $purpose,
                'code_hash' => $this->hash($code),
                'expires_at' => now()->addMinutes($config['ttl_minutes']),
                'ip_address' => $ip,
            ]);
        });

        $this->sender->send($phone, $code, $config['ttl_minutes']);

        return $otp;
    }

    /** True once, for the latest unexpired code; each wrong guess counts against the attempt limit. */
    public function verify(string $phone, string $code, string $purpose = 'login'): bool
    {
        $maxAttempts = config('services.otp.max_attempts');

        return DB::transaction(function () use ($phone, $code, $purpose, $maxAttempts) {
            $otp = OtpCode::where('phone', $phone)->where('purpose', $purpose)
                ->whereNull('consumed_at')->where('expires_at', '>', now())
                ->latest()->lockForUpdate()->first();

            if (! $otp || $otp->attempts >= $maxAttempts) {
                return false;
            }

            $otp->increment('attempts');

            if (! hash_equals($otp->code_hash, $this->hash($code))) {
                return false;
            }

            $otp->forceFill(['consumed_at' => now()])->save();

            return true;
        });
    }

    private function hash(string $code): string
    {
        return hash_hmac('sha256', $code, config('app.key'));
    }
}
