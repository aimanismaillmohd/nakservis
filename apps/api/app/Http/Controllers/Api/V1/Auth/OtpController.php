<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Otp\OtpCooldownException;
use App\Services\Otp\OtpService;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class OtpController extends Controller
{
    public function __construct(private readonly OtpService $otp) {}

    /** POST /api/v1/auth/otp/request */
    public function request(Request $request): JsonResponse
    {
        $phone = $this->phone($request);

        try {
            $this->otp->issue($phone, $request->ip());
        } catch (OtpCooldownException $e) {
            return response()->json(['message' => __('Please wait :seconds seconds before requesting another code.', ['seconds' => $e->retryAfterSeconds]), 'retry_after' => $e->retryAfterSeconds], 429)
                ->header('Retry-After', (string) $e->retryAfterSeconds);
        }

        // Same answer whether or not the number is registered, so numbers cannot be enumerated.
        return response()->json([
            'message' => __('Verification code sent.'),
            'expires_in' => config('services.otp.ttl_minutes') * 60,
            'resend_in' => config('services.otp.resend_cooldown_seconds'),
        ], 202);
    }

    /** POST /api/v1/auth/otp/verify */
    public function verify(Request $request): JsonResponse
    {
        $phone = $this->phone($request);
        $data = $request->validate([
            'code' => ['required', 'digits:6'],
            'role' => ['required', Rule::in([UserRole::Customer->value, UserRole::Supplier->value])],
            'device_name' => ['required', 'string', 'max:100'],
        ]);

        if (! $this->otp->verify($phone, $data['code'])) {
            throw ValidationException::withMessages(['code' => __('The code is invalid or has expired.')]);
        }

        $role = UserRole::from($data['role']);
        $user = User::where('phone', $phone)->first();

        if ($user && $user->role !== $role) {
            return response()->json([
                'message' => __($user->role->value === 'customer'
                    ? 'This phone number is already registered as a customer account.'
                    : 'This phone number is already registered as a supplier account.'),
            ], 409);
        }

        if ($user && $user->status === UserStatus::Suspended) {
            return response()->json(['message' => __('This account is suspended. Please contact support.')], 403);
        }

        $isNew = ! $user;
        if ($isNew) {
            $user = DB::transaction(function () use ($phone, $role) {
                $user = User::create([
                    'phone' => $phone,
                    'phone_verified_at' => now(),
                    'role' => $role,
                    'status' => UserStatus::Active,
                ]);
                $role === UserRole::Customer
                    ? $user->customerProfile()->create([])
                    : $user->supplierProfile()->create([]);

                return $user;
            });
        }

        $user->forceFill(['last_login_at' => now()])->save();
        $token = $user->createToken($data['device_name'])->plainTextToken;

        return response()->json([
            'token' => $token,
            'token_type' => 'Bearer',
            'is_new' => $isNew,
            'user' => UserResource::make($user->load('customerProfile', 'supplierProfile')),
        ], $isNew ? 201 : 200);
    }

    private function phone(Request $request): string
    {
        $request->validate(['phone' => ['required', 'string', 'max:20']]);
        $phone = PhoneNumber::normalize($request->input('phone'));

        if (! $phone) {
            throw ValidationException::withMessages(['phone' => __('Enter a valid Malaysian mobile number.')]);
        }

        return $phone;
    }
}
