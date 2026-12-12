<?php

namespace App\Enums;

enum PaymentStatus: string
{
    /** Checkout started; waiting for the bank or eWallet. */
    case Pending = 'pending';
    case Paid = 'paid';
    /** Declined, cancelled by the customer, or abandoned past `payments.pending_minutes`. */
    case Failed = 'failed';
    /** Money received but the job will not go ahead (booking cancelled, or quotation changed while paying). */
    case RefundDue = 'refund_due';
    case Refunded = 'refunded';
}
