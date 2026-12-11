<?php

namespace App\Enums;

enum BookingStatus: string
{
    /** Looking for a supplier: one invitation open at a time. */
    case Matching = 'matching';
    case Accepted = 'accepted';
    /** Every matching supplier declined or let the invitation expire, or none matched. */
    case NoSupplier = 'no_supplier';
    case Cancelled = 'cancelled';

    public function canCancel(): bool
    {
        return in_array($this, [self::Matching, self::Accepted], true);
    }
}
