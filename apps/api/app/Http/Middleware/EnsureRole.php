<?php

namespace App\Http\Middleware;

use App\Enums\UserRole;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Usage: ->middleware('role:supplier') or 'role:admin,supplier'. Also blocks suspended accounts. */
class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        if (! $user || ! $user->isActive()) {
            abort(403, __('This account is not active.'));
        }

        $allowed = array_map(fn (string $r) => UserRole::from($r), $roles);
        if (! in_array($user->role, $allowed, true)) {
            abort(403, __('You do not have access to this resource.'));
        }

        return $next($request);
    }
}
