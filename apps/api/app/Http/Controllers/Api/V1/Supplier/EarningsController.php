<?php

namespace App\Http\Controllers\Api\V1\Supplier;

use App\Http\Controllers\Controller;
use App\Models\Payout;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** The supplier's earnings: what NAKservis! has paid them and still owes them (ADR 0007). */
class EarningsController extends Controller
{
    /** GET /api/v1/supplier/earnings — totals, this month, and payouts newest first (30 per page). */
    public function __invoke(Request $request): JsonResponse
    {
        $profile = $request->user()->supplierProfile()->firstOrCreate([]);
        $payouts = Payout::where('supplier_profile_id', $profile->id);

        $tz = config('booking.timezone');
        $monthStart = now($tz)->startOfMonth();
        $sum = fn ($query) => [
            'jobs' => (clone $query)->count(),
            'earned_sen' => (int) (clone $query)->sum('net_sen'),
            'customers_paid_sen' => (int) (clone $query)->sum('gross_sen'),
            'commission_sen' => (int) (clone $query)->sum('commission_sen'),
        ];

        $page = (clone $payouts)->with('booking.service')->latest()->paginate(30);

        return response()->json([
            'data' => [
                'payout_percent' => 100 - config('payments.commission_percent'),
                'totals' => [
                    ...$sum(clone $payouts),
                    'paid_sen' => (int) (clone $payouts)->where('status', 'paid')->sum('net_sen'),
                    'due_sen' => (int) (clone $payouts)->where('status', 'due')->sum('net_sen'),
                ],
                'this_month' => [
                    'month' => $monthStart->format('Y-m'),
                    ...$sum((clone $payouts)->where('created_at', '>=', $monthStart->copy()->utc())),
                ],
                'payouts' => collect($page->items())->map(fn (Payout $p) => [
                    'id' => $p->id,
                    'status' => $p->status,
                    'gross_sen' => $p->gross_sen,
                    'commission_sen' => $p->commission_sen,
                    'net_sen' => $p->net_sen,
                    'due_by' => $p->due_by?->format('Y-m-d'),
                    'paid_at' => $p->paid_at?->toIso8601String(),
                    'reference' => $p->reference,
                    'created_at' => $p->created_at->toIso8601String(),
                    'booking' => [
                        'id' => $p->booking->id,
                        'reference' => $p->booking->reference,
                        'service' => $p->booking->service?->name,
                        'completed_at' => $p->booking->completed_at?->toIso8601String(),
                    ],
                ])->values(),
            ],
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage()],
        ]);
    }
}
