<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class SessionController extends Controller
{
    /** GET /api/v1/me */
    public function me(Request $request): UserResource
    {
        return UserResource::make($request->user()->load('customerProfile', 'supplierProfile'));
    }

    /** POST /api/v1/auth/logout — revokes only the token used for this request. */
    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }
}
