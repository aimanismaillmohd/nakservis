<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seeds reference data only. No user accounts are seeded, so there are no default passwords.
     * Create an admin with: php artisan nakservis:create-admin
     */
    public function run(): void
    {
        $this->call([CatalogueSeeder::class, AreaSeeder::class]);
    }
}
