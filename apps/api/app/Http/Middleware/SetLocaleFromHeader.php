<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Answers in the language the app asks for with Accept-Language: Bahasa Melayu (`ms`) or English (ADR 0010).
 * Requests without the header (the admin site, payment callbacks) stay in English.
 */
class SetLocaleFromHeader
{
    public function handle(Request $request, Closure $next): Response
    {
        $language = strtolower(substr((string) $request->header('Accept-Language'), 0, 2));
        app()->setLocale($language === 'ms' ? 'ms' : 'en');

        return $next($request);
    }
}
