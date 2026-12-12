<?php

// In-app payment (ADR 0007). Customers pay by FPX online banking or Touch 'n Go eWallet only; no cash.
return [
    // `test` = the local test payment page (refused in production). A real provider is added as a new driver.
    'driver' => env('PAYMENT_DRIVER', 'test'),

    // Methods customers can choose. Keys are stored on payments.
    'methods' => [
        'fpx' => 'FPX online banking',
        'tng' => "Touch 'n Go eWallet",
    ],

    // NAKservis! commission on each job, in percent of the paid amount: 25 %, so the supplier receives 75 % (ADR 0007).
    'commission_percent' => (float) env('PLATFORM_COMMISSION_PERCENT', 25),

    // Suppliers are paid by bank transfer within this many working days of the job being done.
    'payout_working_days' => (int) env('PAYOUT_WORKING_DAYS', 3),

    // An unfinished checkout is given up after this many minutes, so a new one can start.
    'pending_minutes' => (int) env('PAYMENT_PENDING_MINUTES', 30),
];
