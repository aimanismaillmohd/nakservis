<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Where NAKservis! pays the supplier for completed jobs (ADR 0007). The account number is stored encrypted. */
class BankAccountController extends Controller
{
    /** GET /api/v1/supplier/bank-account — masked. */
    public function show(Request $request): JsonResponse
    {
        return $this->respond($request->user()->supplierProfile()->firstOrCreate([]));
    }

    /** PUT /api/v1/supplier/bank-account — `{bank_name, account_holder, account_number}` */
    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'bank_name' => ['required', 'string', 'max:80'],
            'account_holder' => ['required', 'string', 'max:120'],
            'account_number' => ['required', 'string', 'regex:/^[0-9]{6,20}$/'],
        ], ['account_number.regex' => __('Enter the account number as 6 to 20 digits, without spaces or dashes.')]);

        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $profile->forceFill([
            'bank_name' => $data['bank_name'],
            'bank_account_holder' => $data['account_holder'],
            'bank_account_number' => $data['account_number'],
        ])->save();
        AuditLog::record($request->user(), 'supplier.bank_account_updated', $profile, [
            'bank_name' => $data['bank_name'], 'account_number_last4' => substr($data['account_number'], -4),
        ]);

        return $this->respond($profile);
    }

    private function respond($profile): JsonResponse
    {
        return response()->json(['data' => $profile->bank_name ? [
            'bank_name' => $profile->bank_name,
            'account_holder' => $profile->bank_account_holder,
            'account_number_last4' => substr((string) $profile->bank_account_number, -4),
        ] : null]);
    }
}
