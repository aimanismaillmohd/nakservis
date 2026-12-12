<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;

/** GET /api/v1/support — how to reach NAKservis! support (public; values from config/support.php). */
class SupportController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $phone = config('support.phone');
        $phone = is_string($phone) && preg_match('/^\+60\d{8,10}$/', $phone) ? $phone : null;
        $email = config('support.email');
        $email = is_string($email) && filter_var($email, FILTER_VALIDATE_EMAIL) ? $email : null;
        $hours = config('support.hours');

        return response()->json(['data' => [
            'phone' => $phone,
            'whatsapp_url' => $phone ? 'https://wa.me/'.ltrim($phone, '+') : null,
            'email' => $email,
            'hours' => is_string($hours) && $hours !== '' ? $hours : null,
        ]]);
    }
}
