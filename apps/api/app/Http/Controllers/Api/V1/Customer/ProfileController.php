<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\CustomerProfileResource;
use App\Models\CustomerProfile;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    /** GET /api/v1/customer/profile */
    public function show(Request $request): CustomerProfileResource
    {
        return CustomerProfileResource::make($this->profile($request));
    }

    /** PUT /api/v1/customer/profile */
    public function update(Request $request): CustomerProfileResource
    {
        $data = $request->validate([
            'full_name' => ['required', 'string', 'max:120'],
            'email' => ['nullable', 'email', 'max:255'],
            'preferred_language' => ['sometimes', Rule::in(['ms', 'en'])],
        ]);

        $user = $request->user();
        $profile = $this->profile($request);
        $profile->update($data);
        $user->update(['name' => $data['full_name']]);

        return CustomerProfileResource::make($profile);
    }

    private function profile(Request $request): CustomerProfile
    {
        $profile = $request->user()->customerProfile()->firstOrCreate([]);
        $profile->wasRecentlyCreated = false; // created on demand; still a 200, not a 201

        return $profile;
    }
}
