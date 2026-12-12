<?php

namespace Tests\Feature\Supplier;

use App\Models\Area;
use App\Models\Booking;
use App\Models\Payout;
use App\Models\Service;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class EarningsTest extends TestCase
{
    use RefreshDatabase;

    public function test_supplier_sees_paid_due_and_this_month_for_their_own_payouts_only(): void
    {
        $this->travelTo(Carbon::parse('2026-12-12 10:00', 'Asia/Kuala_Lumpur'));
        $user = User::factory()->supplier()->create();
        $profile = $user->supplierProfile()->create(['business_name' => 'Ahmad Cool']);
        $other = User::factory()->supplier()->create()->supplierProfile()->create(['business_name' => 'Other']);
        $customer = User::factory()->customer()->create();
        $service = Service::factory()->create(['name' => 'Chemical wash']);
        $area = Area::factory()->create();

        $payout = function ($supplier, int $gross, string $status, string $when) use ($customer, $service, $area) {
            $booking = Booking::create([
                'customer_id' => $customer->id, 'service_id' => $service->id, 'area_id' => $area->id,
                'address' => 'No. 12', 'preferred_date' => '2026-12-11',
            ]);
            $booking->forceFill(['supplier_profile_id' => $supplier->id])->save();
            $commission = intdiv($gross, 4);
            $p = Payout::create([
                'booking_id' => $booking->id, 'supplier_profile_id' => $supplier->id, 'gross_sen' => $gross,
                'commission_sen' => $commission, 'net_sen' => $gross - $commission, 'due_by' => '2026-12-15',
            ]);
            $p->forceFill(['status' => $status, 'paid_at' => $status === 'paid' ? now() : null, 'created_at' => Carbon::parse($when, 'Asia/Kuala_Lumpur')])->save();

            return $p;
        };
        $payout($profile, 20000, 'paid', '2026-11-20 09:00'); // last month, paid
        $payout($profile, 40000, 'due', '2026-12-01 08:00');  // this month, due
        $payout($other, 99900, 'due', '2026-12-02 08:00');    // someone else's

        $this->actingAs($user)->getJson('/api/v1/supplier/earnings')
            ->assertOk()
            ->assertJsonPath('data.payout_percent', 75)
            ->assertJsonPath('data.totals.jobs', 2)
            ->assertJsonPath('data.totals.earned_sen', 45000)
            ->assertJsonPath('data.totals.paid_sen', 15000)
            ->assertJsonPath('data.totals.due_sen', 30000)
            ->assertJsonPath('data.totals.commission_sen', 15000)
            ->assertJsonPath('data.this_month.month', '2026-12')
            ->assertJsonPath('data.this_month.jobs', 1)
            ->assertJsonPath('data.this_month.earned_sen', 30000)
            ->assertJsonCount(2, 'data.payouts')
            ->assertJsonPath('data.payouts.0.status', 'due')
            ->assertJsonPath('data.payouts.0.booking.service', 'Chemical wash');

        $customerUser = User::factory()->customer()->create();
        $this->actingAs($customerUser)->getJson('/api/v1/supplier/earnings')->assertForbidden();
    }
}
