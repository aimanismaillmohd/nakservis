<?php

namespace App\Support;

/** Malaysian mobile numbers, stored in E.164 form (+60…). */
final class PhoneNumber
{
    /**
     * Accepts 012-345 6789, 60123456789, +60 12-345 6789 and similar.
     * Returns +60XXXXXXXXX, or null when it is not a Malaysian mobile number.
     */
    public static function normalize(?string $input): ?string
    {
        if ($input === null) {
            return null;
        }

        $digits = preg_replace('/\D+/', '', $input);

        if (str_starts_with($digits, '60')) {
            $digits = substr($digits, 2);
        } elseif (str_starts_with($digits, '0')) {
            $digits = substr($digits, 1);
        }

        // Mobile prefixes 10–19; 011 numbers have 8 digits after the prefix, others 7.
        if (! preg_match('/^1(1\d{8}|[02-9]\d{7})$/', $digits)) {
            return null;
        }

        return '+60'.$digits;
    }
}
