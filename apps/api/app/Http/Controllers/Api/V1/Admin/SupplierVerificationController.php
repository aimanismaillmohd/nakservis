<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\VerificationStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\SupplierProfileResource;
use App\Models\AuditLog;
use App\Models\SupplierProfile;
use App\Services\Notices;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class SupplierVerificationController extends Controller
{
    /** GET /api/v1/admin/suppliers?status=pending */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(VerificationStatus::class)]]);

        $suppliers = SupplierProfile::with('user', 'services')
            ->when($request->query('status'), fn ($q, $status) => $q->where('verification_status', $status))
            ->orderByRaw('submitted_at asc nulls last')
            ->paginate(25);

        return SupplierProfileResource::collection($suppliers);
    }

    /** GET /api/v1/admin/suppliers/{supplier} */
    public function show(SupplierProfile $supplier): SupplierProfileResource
    {
        return SupplierProfileResource::make($supplier->load('user', 'services', 'availabilities', 'areas')->loadCount('reviews')->loadAvg('reviews', 'rating'));
    }

    /** POST /api/v1/admin/suppliers/{supplier}/approve */
    public function approve(Request $request, SupplierProfile $supplier): SupplierProfileResource|JsonResponse
    {
        return $this->decide($request, $supplier, VerificationStatus::Approved);
    }

    /** POST /api/v1/admin/suppliers/{supplier}/reject */
    public function reject(Request $request, SupplierProfile $supplier): SupplierProfileResource|JsonResponse
    {
        $request->validate(['reason' => ['required', 'string', 'max:1000']]);

        return $this->decide($request, $supplier, VerificationStatus::Rejected);
    }

    private function decide(Request $request, SupplierProfile $supplier, VerificationStatus $to): SupplierProfileResource|JsonResponse
    {
        return DB::transaction(function () use ($request, $supplier, $to) {
            // Lock so two admins cannot decide the same application at once.
            $supplier = SupplierProfile::whereKey($supplier->id)->lockForUpdate()->first();

            if ($supplier->verification_status !== VerificationStatus::Pending) {
                return response()->json([
                    'message' => "Only pending applications can be decided. This one is {$supplier->verification_status->value}.",
                ], 409);
            }

            $supplier->forceFill([
                'verification_status' => $to,
                'verified_at' => $to === VerificationStatus::Approved ? now() : null,
                'verified_by' => $request->user()->id,
                'rejection_reason' => $to === VerificationStatus::Rejected ? $request->input('reason') : null,
            ])->save();

            AuditLog::record($request->user(), 'supplier.'.$to->value, $supplier, array_filter([
                'from' => 'pending',
                'to' => $to->value,
                'reason' => $request->input('reason'),
            ]));
            Notices::verification($supplier);

            return SupplierProfileResource::make($supplier->load('user', 'services'));
        });
    }
}
