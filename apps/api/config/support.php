<?php

/*
 * How customers and suppliers reach NAKservis! (shown on the apps' Help screen). Set by the owner in .env;
 * empty values are hidden, and the apps say support details are coming.
 */
return [
    // Malaysian mobile in E.164, e.g. +60123456789. Used for WhatsApp and calls.
    'phone' => env('SUPPORT_PHONE'),
    'email' => env('SUPPORT_EMAIL'),
    // Free text, e.g. "Mon–Sat, 9 am – 6 pm".
    'hours' => env('SUPPORT_HOURS'),
];
