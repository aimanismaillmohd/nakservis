<?php

namespace Database\Seeders;

use App\Models\Area;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

/** Starter areas for the Klang Valley. Safe to run again: matches on slug. Admins add more in the dashboard. */
class AreaSeeder extends Seeder
{
    public const AREAS = [
        'Kuala Lumpur' => [
            'Bangsar', 'Bukit Bintang', 'Bukit Jalil', 'Cheras', 'City Centre (KLCC)', 'Kepong', 'Mont Kiara',
            'Sentul', 'Setapak', 'Sri Petaling', 'Taman Tun Dr Ismail', 'Wangsa Maju',
        ],
        'Selangor' => [
            'Ampang', 'Bangi', 'Cyberjaya', 'Kajang', 'Klang', 'Petaling Jaya', 'Puchong', 'Rawang',
            'Selayang', 'Seri Kembangan', 'Shah Alam', 'Subang Jaya',
        ],
        'Putrajaya' => ['Putrajaya'],
    ];

    public function run(): void
    {
        foreach (self::AREAS as $state => $names) {
            foreach ($names as $i => $name) {
                Area::updateOrCreate(
                    ['slug' => self::slug($state, $name)],
                    ['state' => $state, 'name' => $name, 'sort_order' => $i + 1, 'is_active' => true],
                );
            }
        }
    }

    public static function slug(string $state, string $name): string
    {
        return Str::slug($state === $name ? $name : "{$state} {$name}");
    }
}
