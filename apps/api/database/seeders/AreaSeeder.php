<?php

namespace Database\Seeders;

use App\Models\Area;
use App\Models\Booking;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Every state and district in Malaysia (ADR 0005). Safe to run again: matches on slug and never changes
 * whether an existing district is open, so admin choices survive. Federal territories and Perlis have
 * no districts and are one entry each.
 */
class AreaSeeder extends Seeder
{
    public const DISTRICTS = [
        'Johor' => ['Batu Pahat', 'Johor Bahru', 'Kluang', 'Kota Tinggi', 'Kulai', 'Mersing', 'Muar', 'Pontian', 'Segamat', 'Tangkak'],
        'Kedah' => ['Baling', 'Bandar Baharu', 'Kota Setar', 'Kuala Muda', 'Kubang Pasu', 'Kulim', 'Langkawi', 'Padang Terap', 'Pendang', 'Pokok Sena', 'Sik', 'Yan'],
        'Kelantan' => ['Bachok', 'Gua Musang', 'Jeli', 'Kota Bharu', 'Kuala Krai', 'Machang', 'Pasir Mas', 'Pasir Puteh', 'Tanah Merah', 'Tumpat'],
        'Kuala Lumpur' => ['Kuala Lumpur'],
        'Labuan' => ['Labuan'],
        'Melaka' => ['Alor Gajah', 'Jasin', 'Melaka Tengah'],
        'Negeri Sembilan' => ['Jelebu', 'Jempol', 'Kuala Pilah', 'Port Dickson', 'Rembau', 'Seremban', 'Tampin'],
        'Pahang' => ['Bentong', 'Bera', 'Cameron Highlands', 'Jerantut', 'Kuantan', 'Lipis', 'Maran', 'Pekan', 'Raub', 'Rompin', 'Temerloh'],
        'Perak' => ['Bagan Datuk', 'Batang Padang', 'Hilir Perak', 'Hulu Perak', 'Kampar', 'Kerian', 'Kinta', 'Kuala Kangsar', 'Larut, Matang dan Selama', 'Manjung', 'Muallim', 'Perak Tengah'],
        'Perlis' => ['Perlis'],
        'Pulau Pinang' => ['Barat Daya', 'Seberang Perai Selatan', 'Seberang Perai Tengah', 'Seberang Perai Utara', 'Timur Laut'],
        'Putrajaya' => ['Putrajaya'],
        'Sabah' => [
            'Beaufort', 'Beluran', 'Kalabakan', 'Keningau', 'Kinabatangan', 'Kota Belud', 'Kota Kinabalu', 'Kota Marudu', 'Kuala Penyu',
            'Kudat', 'Kunak', 'Lahad Datu', 'Nabawan', 'Papar', 'Penampang', 'Pitas', 'Putatan', 'Ranau', 'Sandakan', 'Semporna',
            'Sipitang', 'Tambunan', 'Tawau', 'Telupid', 'Tenom', 'Tongod', 'Tuaran',
        ],
        'Sarawak' => [
            'Asajaya', 'Bau', 'Belaga', 'Beluru', 'Betong', 'Bintulu', 'Bukit Mabong', 'Dalat', 'Daro', 'Gedong', 'Julau', 'Kabong',
            'Kanowit', 'Kapit', 'Kuching', 'Lawas', 'Limbang', 'Lubok Antu', 'Lundu', 'Marudi', 'Matu', 'Meradong', 'Miri', 'Mukah',
            'Pakan', 'Pusa', 'Samarahan', 'Saratok', 'Sarikei', 'Sebauh', 'Sebuyau', 'Selangau', 'Serian', 'Sibu', 'Siburan',
            'Simunjan', 'Song', 'Sri Aman', 'Subis', 'Tanjung Manis', 'Tatau', 'Tebedu', 'Telang Usan',
        ],
        'Selangor' => ['Gombak', 'Hulu Langat', 'Hulu Selangor', 'Klang', 'Kuala Langat', 'Kuala Selangor', 'Petaling', 'Sabak Bernam', 'Sepang'],
        'Terengganu' => ['Besut', 'Dungun', 'Hulu Terengganu', 'Kemaman', 'Kuala Nerus', 'Kuala Terengganu', 'Marang', 'Setiu'],
    ];

    /** Open for bookings when first created: the Klang Valley, where NAKservis started. */
    public const OPEN_AT_LAUNCH = [
        'kuala-lumpur', 'putrajaya', 'selangor-petaling', 'selangor-hulu-langat', 'selangor-klang', 'selangor-gombak', 'selangor-sepang',
    ];

    /** Sprint 2 Klang Valley areas → the district they are in. */
    public const LEGACY = [
        'kuala-lumpur-bangsar' => 'kuala-lumpur', 'kuala-lumpur-bukit-bintang' => 'kuala-lumpur',
        'kuala-lumpur-bukit-jalil' => 'kuala-lumpur', 'kuala-lumpur-cheras' => 'kuala-lumpur',
        'kuala-lumpur-city-centre-klcc' => 'kuala-lumpur', 'kuala-lumpur-kepong' => 'kuala-lumpur',
        'kuala-lumpur-mont-kiara' => 'kuala-lumpur', 'kuala-lumpur-sentul' => 'kuala-lumpur',
        'kuala-lumpur-setapak' => 'kuala-lumpur', 'kuala-lumpur-sri-petaling' => 'kuala-lumpur',
        'kuala-lumpur-taman-tun-dr-ismail' => 'kuala-lumpur', 'kuala-lumpur-wangsa-maju' => 'kuala-lumpur',
        'selangor-ampang' => 'selangor-hulu-langat', 'selangor-bangi' => 'selangor-hulu-langat',
        'selangor-cyberjaya' => 'selangor-sepang', 'selangor-kajang' => 'selangor-hulu-langat',
        'selangor-petaling-jaya' => 'selangor-petaling', 'selangor-puchong' => 'selangor-petaling',
        'selangor-rawang' => 'selangor-gombak', 'selangor-selayang' => 'selangor-gombak',
        'selangor-seri-kembangan' => 'selangor-petaling', 'selangor-shah-alam' => 'selangor-petaling',
        'selangor-subang-jaya' => 'selangor-petaling',
    ];

    public function run(): void
    {
        DB::transaction(function () {
            foreach (self::DISTRICTS as $state => $names) {
                foreach ($names as $i => $name) {
                    $slug = self::slug($state, $name);
                    $area = Area::firstOrNew(['slug' => $slug]);
                    if (! $area->exists) {
                        $area->is_open = in_array($slug, self::OPEN_AT_LAUNCH, true);
                    }
                    $area->fill(['state' => $state, 'name' => $name, 'sort_order' => $i + 1, 'is_active' => true])->save();
                }
            }
            $this->moveLegacyAreas();
        });
    }

    /** Moves suppliers' choices and bookings from the Sprint 2 areas to their district, then removes those areas. */
    private function moveLegacyAreas(): void
    {
        foreach (Area::whereIn('slug', array_keys(self::LEGACY))->get() as $old) {
            $district = Area::where('slug', self::LEGACY[$old->slug])->firstOrFail();

            $already = DB::table('supplier_areas')->where('area_id', $district->id)->pluck('supplier_profile_id');
            DB::table('supplier_areas')->where('area_id', $old->id)->whereIn('supplier_profile_id', $already)->delete();
            DB::table('supplier_areas')->where('area_id', $old->id)->update(['area_id' => $district->id, 'updated_at' => now()]);
            Booking::where('area_id', $old->id)->update(['area_id' => $district->id]);

            $old->delete();
        }
    }

    public static function slug(string $state, string $name): string
    {
        return Str::slug($state === $name ? $name : "{$state} {$name}");
    }
}
