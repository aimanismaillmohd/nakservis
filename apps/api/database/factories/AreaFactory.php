<?php

namespace Database\Factories;

use App\Models\Area;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/** @extends Factory<Area> */
class AreaFactory extends Factory
{
    public function definition(): array
    {
        $name = ucfirst(fake()->unique()->word()).' '.fake()->unique()->numberBetween(1, 99999);

        return [
            'state' => 'Kuala Lumpur',
            'name' => $name,
            'slug' => Str::slug('kuala-lumpur-'.$name),
            'sort_order' => 0,
            'is_active' => true,
            'is_open' => true,
        ];
    }

    /** A district customers cannot book in yet. */
    public function notOpen(): static
    {
        return $this->state(['is_open' => false]);
    }
}
