<?php

namespace App\Enums;

enum QuotationStatus: string
{
    /** Waiting for the customer. At most one per booking. */
    case Pending = 'pending';
    /** The customer agreed. At most one per booking; the job may start. */
    case Approved = 'approved';
    case Declined = 'declined';
    /** The supplier sent a newer quotation before the customer answered. */
    case Replaced = 'replaced';
    /** The booking was cancelled before the customer answered. */
    case Withdrawn = 'withdrawn';
}
