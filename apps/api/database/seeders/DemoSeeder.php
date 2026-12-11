<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Enums\VerificationStatus;
use App\Models\Area;
use App\Models\Service;
use App\Models\User;
use Illuminate\Database\Seeder;
use RuntimeException;

/**
 * Sample customers and suppliers for local demos only. All names and numbers are fake.
 * Run: php artisan db:seed --class=DemoSeeder
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->isProduction()) {
            throw new RuntimeException('DemoSeeder must not run in production.');
        }

        $this->call([CatalogueSeeder::class, AreaSeeder::class]);

        $suppliers = [
            ['Kilat Electrical Works', 'Rahman Yusof', 'Petaling Jaya', 'company', '202301012345', VerificationStatus::Pending, ['electrical-wiring-check', 'electrical-power-trip-troubleshooting'], ['selangor-petaling-jaya', 'selangor-subang-jaya']],
            ['Bersih Home Cleaning', 'Nurul Huda', 'Shah Alam', 'individual', null, VerificationStatus::Pending, ['cleaning-general-house-cleaning', 'cleaning-move-in-move-out-cleaning'], ['selangor-shah-alam', 'selangor-klang']],
            ['Ahmad Cool Services', 'Ahmad Zaki', 'Kuala Lumpur', 'company', '201901098765', VerificationStatus::Approved, ['aircond-chemical-wash', 'aircond-general-servicing', 'aircond-gas-top-up'], ['kuala-lumpur-cheras', 'kuala-lumpur-wangsa-maju', 'kuala-lumpur-setapak', 'selangor-ampang']],
            ['Paip Pro Plumbing', 'Lim Wei Jie', 'Cheras', 'company', null, VerificationStatus::Draft, [], []],
        ];

        foreach ($suppliers as $i => [$business, $contact, $area, $type, $ssm, $status, $serviceSlugs, $areaSlugs]) {
            $user = User::firstOrCreate(
                ['phone' => '+6011000000'.($i + 10)],
                ['name' => $contact, 'role' => UserRole::Supplier, 'phone_verified_at' => now()],
            );
            $profile = $user->supplierProfile()->firstOrCreate([], [
                'business_name' => $business, 'contact_name' => $contact, 'service_area' => $area,
                'business_type' => $type, 'ssm_number' => $ssm,
            ]);
            $profile->forceFill([
                'verification_status' => $status,
                'submitted_at' => $status === VerificationStatus::Draft ? null : now()->subDays(3 - min($i, 2)),
                'verified_at' => $status === VerificationStatus::Approved ? now()->subDay() : null,
            ])->save();
            $profile->services()->sync(Service::whereIn('slug', $serviceSlugs)->pluck('id'));
            $profile->areas()->sync(Area::whereIn('slug', $areaSlugs)->pluck('id'));
            if ($profile->availabilities()->doesntExist() && $serviceSlugs) {
                $profile->availabilities()->createMany([
                    ['day_of_week' => 1, 'start_time' => '09:00', 'end_time' => '18:00'],
                    ['day_of_week' => 3, 'start_time' => '09:00', 'end_time' => '18:00'],
                    ['day_of_week' => 6, 'start_time' => '10:00', 'end_time' => '14:00'],
                ]);
            }
        }

        foreach (['Siti Nurhaliza', 'Ravi Kumar', 'Tan Mei Ling'] as $i => $name) {
            $user = User::firstOrCreate(
                ['phone' => '+6011000001'.($i + 10)],
                ['name' => $name, 'role' => UserRole::Customer, 'phone_verified_at' => now()],
            );
            $user->customerProfile()->firstOrCreate([], ['full_name' => $name]);
        }
    }
}
