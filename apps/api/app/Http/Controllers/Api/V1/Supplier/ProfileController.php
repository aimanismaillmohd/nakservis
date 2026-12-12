<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Enums\VerificationStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\SupplierProfileResource;
use App\Models\AuditLog;
use App\Models\SupplierProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    /** GET /api/v1/supplier/profile */
    public function show(Request $request): SupplierProfileResource
    {
        return SupplierProfileResource::make($this->profile($request)->load('services', 'availabilities', 'areas')->loadCount('reviews')->loadAvg('reviews', 'rating'));
    }

    /** PUT /api/v1/supplier/profile */
    public function update(Request $request): SupplierProfileResource|JsonResponse
    {
        $profile = $this->profile($request);
        $data = $request->validate([
            'business_name' => ['sometimes', 'required', 'string', 'max:150'],
            'business_type' => ['sometimes', 'required', Rule::in(['individual', 'company'])],
            'ssm_number' => ['nullable', 'string', 'max:30', 'required_if:business_type,company'],
            'contact_name' => ['sometimes', 'required', 'string', 'max:120'],
            'service_area' => ['nullable', 'string', 'max:150'], // free-text notes; matching uses areas
            'bio' => ['nullable', 'string', 'max:1000'],
            'team_size' => ['sometimes', 'required', 'integer', 'between:1,500'],
            'preferred_language' => ['sometimes', Rule::in(['ms', 'en'])],
        ]);

        $identityChanges = array_filter(
            Arr::only($data, SupplierProfile::IDENTITY_FIELDS),
            fn ($value, $key) => $value !== $profile->{$key},
            ARRAY_FILTER_USE_BOTH,
        );
        if ($identityChanges && ! $profile->verification_status->allowsIdentityEdits()) {
            return response()->json([
                'message' => __('Business name, type and SSM number cannot be changed while your profile is under review or verified. Please contact support.'),
            ], 409);
        }

        $profile->update($data);
        if (isset($data['contact_name'])) {
            $request->user()->update(['name' => $data['contact_name']]);
        }

        return SupplierProfileResource::make($profile->load('services', 'availabilities', 'areas')->loadCount('reviews')->loadAvg('reviews', 'rating'));
    }

    /** POST /api/v1/supplier/profile/submit — sends the profile for admin verification. */
    public function submit(Request $request): SupplierProfileResource|JsonResponse
    {
        $profile = $this->profile($request);

        if (! $profile->verification_status->canSubmit()) {
            return response()->json(['message' => __('This profile cannot be submitted now.')], 409);
        }

        $missing = collect(['business_name', 'business_type', 'contact_name', 'team_size'])
            ->filter(fn ($field) => blank($profile->{$field}))->values();
        if ($profile->business_type === 'company' && blank($profile->ssm_number)) {
            $missing->push('ssm_number');
        }
        if (! $profile->services()->exists()) {
            $missing->push('services');
        }
        if (! $profile->areas()->exists()) {
            $missing->push('areas');
        }
        if (blank($profile->bank_name) || blank($profile->bank_account_number)) {
            $missing->push('bank_account');
        }
        if ($missing->isNotEmpty()) {
            return response()->json([
                'message' => __('Complete your profile before submitting it for verification.'),
                'missing' => $missing->all(),
            ], 422);
        }

        $from = $profile->verification_status->value;
        $profile->forceFill([
            'verification_status' => VerificationStatus::Pending,
            'submitted_at' => now(),
            'rejection_reason' => null,
        ])->save();
        AuditLog::record($request->user(), 'supplier.submitted', $profile, ['from' => $from, 'to' => 'pending']);

        return SupplierProfileResource::make($profile->load('services', 'availabilities', 'areas')->loadCount('reviews')->loadAvg('reviews', 'rating'));
    }

    private function profile(Request $request): SupplierProfile
    {
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $profile->wasRecentlyCreated = false; // created on demand; still a 200, not a 201

        return $profile;
    }
}
