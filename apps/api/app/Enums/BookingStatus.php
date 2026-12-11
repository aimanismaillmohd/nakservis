<?php

namespace App\Enums;

enum BookingStatus: string
{
    /** Looking for a supplier: one invitation open at a time. */
    case Matching = 'matching';
    /** A supplier accepted and set the visit time. Quotations are sent and answered here. */
    case Accepted = 'accepted';
    /** The customer approved a quotation and the supplier started work. */
    case InProgress = 'in_progress';
    case Completed = 'completed';
    /** Every matching supplier declined or let the invitation expire, or none matched. */
    case NoSupplier = 'no_supplier';
    case Cancelled = 'cancelled';

    /** Customers may cancel until work starts; admins until it is completed. */
    public function canCancel(string $by = 'customer'): bool
    {
        $allowed = $by === 'admin' ? [self::Matching, self::Accepted, self::InProgress] : [self::Matching, self::Accepted];

        return in_array($this, $allowed, true);
    }

    /** A supplier is assigned: customer and supplier see each other's contact details. */
    public function hasSupplier(): bool
    {
        return in_array($this, [self::Accepted, self::InProgress, self::Completed], true);
    }

    /** Still needs work from someone. */
    public function isOpen(): bool
    {
        return in_array($this, [self::Matching, self::Accepted, self::InProgress], true);
    }
}
