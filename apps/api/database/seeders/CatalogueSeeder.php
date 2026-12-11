<?php

namespace Database\Seeders;

use App\Models\Service;
use App\Models\ServiceCategory;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

/** Starter catalogue. Safe to run again: matches on slug and updates in place. */
class CatalogueSeeder extends Seeder
{
    public function run(): void
    {
        $catalogue = [
            ['Aircond', 'aircond', 'Servicing, cleaning and repair of air conditioners.', [
                'General servicing', 'Chemical wash', 'Gas top-up', 'Repair / diagnosis', 'Installation',
            ]],
            ['Plumbing', 'plumbing', 'Leaks, pipes, taps, toilets and water heaters.', [
                'Leak repair', 'Pipe replacement', 'Toilet and tap repair', 'Water heater installation', 'Clogged drain',
            ]],
            ['Electrical', 'electrical', 'Wiring, lighting, sockets and power trips.', [
                'Power trip troubleshooting', 'Wiring check', 'Lighting installation', 'Socket and switch repair', 'Ceiling fan installation',
            ]],
            ['Cleaning', 'cleaning', 'Home and move-in / move-out cleaning.', [
                'General house cleaning', 'Move-in / move-out cleaning', 'Sofa and mattress cleaning', 'Post-renovation cleaning',
            ]],
            ['Renovation', 'renovation', 'Small renovations and home improvements.', [
                'Painting', 'Tiling', 'Ceiling repair', 'Carpentry', 'Inspection and quotation',
            ]],
            ['Pest Control', 'pest-control', 'Termites, cockroaches, rodents and mosquitoes.', [
                'Termite treatment', 'Cockroach and ant control', 'Rodent control', 'Mosquito fogging',
            ]],
        ];

        foreach ($catalogue as $i => [$name, $slug, $description, $services]) {
            $category = ServiceCategory::updateOrCreate(
                ['slug' => $slug],
                ['name' => $name, 'description' => $description, 'icon' => $slug, 'sort_order' => $i + 1, 'is_active' => true],
            );

            foreach ($services as $j => $serviceName) {
                Service::updateOrCreate(
                    ['slug' => $slug.'-'.Str::slug($serviceName)],
                    ['service_category_id' => $category->id, 'name' => $serviceName, 'sort_order' => $j + 1, 'is_active' => true],
                );
            }
        }
    }
}
