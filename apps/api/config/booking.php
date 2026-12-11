<?php

return [
    // Booking dates are Malaysian calendar days.
    'timezone' => 'Asia/Kuala_Lumpur',

    // Earliest and latest preferred date, in days from today.
    'min_days_ahead' => (int) env('BOOKING_MIN_DAYS_AHEAD', 1),
    'max_days_ahead' => (int) env('BOOKING_MAX_DAYS_AHEAD', 14),

    // How long a supplier has to accept an invitation (ADR 0004: 2 hours).
    'invitation_minutes' => (int) env('BOOKING_INVITATION_MINUTES', 120),

    // Suppliers tried one at a time; after this many the booking becomes no_supplier.
    'max_invitations' => (int) env('BOOKING_MAX_INVITATIONS', 5),

    // Bookings a customer may have waiting for a supplier at once.
    'max_open_per_customer' => (int) env('BOOKING_MAX_OPEN_PER_CUSTOMER', 3),

    // Quotations (ADR 0006). Amounts in sen: RM 1 = 100 sen.
    'max_quotations' => (int) env('BOOKING_MAX_QUOTATIONS', 5),
    'max_quotation_items' => 20,
    'max_quotation_total_sen' => (int) env('BOOKING_MAX_QUOTATION_TOTAL_SEN', 5_000_000), // RM 50,000
];
