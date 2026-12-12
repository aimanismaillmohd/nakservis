<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\PaymentResource;
use App\Http\Resources\PayoutResource;
use App\Models\Payment;
use App\Models\Payout;
use App\Services\Payments\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Payouts owed to suppliers and refunds owed to customers (ADR 0007). */
class MoneyController extends Controller
{
    public function __construct(private readonly PaymentService $payments) {}

    /** GET /api/v1/admin/payouts?status=due|paid — due: earliest first. */
    public function payouts(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', 'in:due,paid']]);
        $status = $request->query('status', 'due');

        return PayoutResource::collection(Payout::with('supplier', 'booking')->where('status', $status)
            ->orderBy($status === 'due' ? 'due_by' : 'paid_at', $status === 'due' ? 'asc' : 'desc')->paginate(50));
    }

    /** POST /api/v1/admin/payouts/{payout}/paid — `{reference}` of the bank transfer. */
    public function payoutPaid(Request $request, Payout $payout): PayoutResource
    {
        $data = $request->validate(['reference' => ['required', 'string', 'max:120']]);

        return PayoutResource::make($this->payments->markPayoutPaid($payout, $data['reference'], $request->user())->load('supplier', 'booking'));
    }

    /** GET /api/v1/admin/payments?status= — default: refunds to make. */
    public function payments(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', 'in:pending,paid,failed,refund_due,refunded']]);

        return PaymentResource::collection(Payment::with('booking')->where('status', $request->query('status', 'refund_due'))->latest()->paginate(50));
    }

    /** POST /api/v1/admin/payments/{payment}/refunded — `{reference}` of the refund made in the provider's dashboard. */
    public function refunded(Request $request, Payment $payment): PaymentResource
    {
        $data = $request->validate(['reference' => ['required', 'string', 'max:120']]);

        return PaymentResource::make($this->payments->markRefunded($payment, $data['reference'], $request->user())->load('booking'));
    }
}
