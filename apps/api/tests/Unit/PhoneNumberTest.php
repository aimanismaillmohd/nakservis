<?php

namespace Tests\Unit;

use App\Support\PhoneNumber;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class PhoneNumberTest extends TestCase
{
    #[DataProvider('valid')]
    public function test_normalizes_malaysian_mobile_numbers(string $input, string $expected): void
    {
        $this->assertSame($expected, PhoneNumber::normalize($input));
    }

    public static function valid(): array
    {
        return [
            ['012-345 6789', '+60123456789'],
            ['0123456789', '+60123456789'],
            ['60123456789', '+60123456789'],
            ['+60 12-345 6789', '+60123456789'],
            ['011-1234 5678', '+601112345678'],
        ];
    }

    #[DataProvider('invalid')]
    public function test_rejects_non_mobile_numbers(?string $input): void
    {
        $this->assertNull(PhoneNumber::normalize($input));
    }

    public static function invalid(): array
    {
        return [[null], [''], ['03-1234 5678'], ['012345'], ['+6512345678'], ['011-123 4567'], ['abc']];
    }
}
