<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AdminLoginController extends Controller
{
    /** POST /api/v1/auth/admin/login */
    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
            'device_name' => ['required', 'string', 'max:100'],
        ]);

        $user = User::where('email', strtolower($data['email']))->where('role', UserRole::Admin)->first();

        if (! $user || ! $user->password || ! Hash::check($data['password'], $user->password) || ! $user->isActive()) {
            throw ValidationException::withMessages(['email' => 'These credentials do not match our records.']);
        }

        $user->forceFill(['last_login_at' => now()])->save();

        return response()->json([
            // Admin tokens expire after 8 hours; phone app tokens stay until logout.
            'token' => $user->createToken($data['device_name'], ['*'], now()->addHours(8))->plainTextToken,
            'token_type' => 'Bearer',
            'user' => UserResource::make($user),
        ]);
    }
}
