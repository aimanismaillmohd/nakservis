<?php

namespace Tests\Feature;

use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\Service;
use App\Models\SupplierProfile;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

/** Messages in the app's language, and notices in each recipient's chosen language (ADR 0010). */
class LocaleTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $supplierUser;

    private SupplierProfile $supplier;

    private Service $service;

    private Area $area;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-10 10:00', 'Asia/Kuala_Lumpur')); // Thursday

        $this->customer = User::factory()->customer()->create();
        $this->customer->customerProfile()->create(['full_name' => 'Siti Aminah', 'preferred_language' => 'en']);
        $this->service = Service::factory()->create(['name' => 'Chemical wash']);
        $this->area = Area::factory()->create(['name' => 'Cheras']);
        $this->supplierUser = User::factory()->supplier()->create();
        $this->supplier = $this->supplierUser->supplierProfile()->create(['business_name' => 'Ahmad Cool', 'contact_name' => 'Ahmad']);
        $this->supplier->forceFill(['verification_status' => VerificationStatus::Approved, 'verified_at' => now()->subDay()])->save();
        $this->supplier->services()->attach($this->service);
        $this->supplier->areas()->attach($this->area);
        $this->supplier->availabilities()->create(['day_of_week' => 6, 'start_time' => '09:00', 'end_time' => '18:00']);
    }

    public function test_the_api_answers_in_the_language_the_app_asks_for(): void
    {
        $this->actingAs($this->customer)->putJson('/api/v1/customer/profile', ['full_name' => ''], ['Accept-Language' => 'ms'])
            ->assertUnprocessable()->assertJsonPath('errors.full_name.0', 'Nama penuh diperlukan.');
        $this->actingAs($this->customer)->putJson('/api/v1/customer/profile', ['full_name' => ''], ['Accept-Language' => 'en'])
            ->assertUnprocessable()->assertJsonPath('errors.full_name.0', 'The full name field is required.');

        $this->area->update(['is_open' => false]);
        $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $this->service->id, 'area_id' => $this->area->id, 'address' => 'No. 12', 'preferred_date' => '2026-12-12',
        ], ['Accept-Language' => 'ms-MY,ms;q=0.9'])
            ->assertJsonPath('errors.area_id.0', 'NAKservis! akan datang ke Cheras tidak lama lagi. Kami belum menerima tempahan di sana.');
    }

    public function test_a_booking_conflict_is_explained_in_malay(): void
    {
        $bookingId = $this->book();
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$bookingId}/cancel")->assertOk();
        $this->actingAs($this->customer)->postJson("/api/v1/customer/bookings/{$bookingId}/cancel", [], ['Accept-Language' => 'ms'])
            ->assertStatus(409)->assertJsonPath('message', 'Tempahan ini tidak boleh lagi dibatalkan.');
    }

    public function test_each_recipient_gets_notices_in_their_own_language(): void
    {
        $bookingId = $this->book(); // the supplier keeps the default, Bahasa Melayu

        $notice = $this->actingAs($this->supplierUser)->getJson('/api/v1/notifications')->json('data.0');
        $this->assertSame('Jemputan kerja baharu', $notice['title']);
        $this->assertSame('Chemical wash di Cheras pada Sab 12 Dis. Balas dalam masa 2 jam atau ia akan diberikan kepada penyedia lain.', $notice['body']);

        $inv = $this->supplier->invitations()->firstOrFail();
        $this->actingAs($this->supplierUser)->postJson("/api/v1/supplier/invitations/{$inv->id}/accept", ['visit_time' => '10:00'])->assertOk();
        $notice = $this->actingAs($this->customer)->getJson('/api/v1/notifications', ['Accept-Language' => 'ms'])->json('data.0');
        $this->assertSame('Ahmad Cool took your booking', $notice['title'], 'the customer chose English');
        $this->assertSame('Visit on Sat 12 Dec at 10:00. They will send you a quotation.', $notice['body']);
        $this->assertNotNull($bookingId);
    }

    private function book(): string
    {
        return $this->actingAs($this->customer)->postJson('/api/v1/customer/bookings', [
            'service_id' => $this->service->id, 'area_id' => $this->area->id, 'address' => 'No. 12', 'preferred_date' => '2026-12-12',
        ])->assertCreated()->json('data.id');
    }
}
