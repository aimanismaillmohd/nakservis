<?php

namespace Database\Factories;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected static ?string $password;

    /** Default: a customer who signs in by phone. */
    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'phone' => '+601'.fake()->unique()->numerify('########'),
            'phone_verified_at' => now(),
            'role' => UserRole::Customer,
            'status' => UserStatus::Active,
        ];
    }

    public function customer(): static
    {
        return $this->state(['role' => UserRole::Customer]);
    }

    public function supplier(): static
    {
        return $this->state(['role' => UserRole::Supplier]);
    }

    public function admin(): static
    {
        return $this->state(fn () => [
            'role' => UserRole::Admin,
            'phone' => null,
            'phone_verified_at' => null,
            'email' => fake()->unique()->safeEmail(),
            'email_verified_at' => now(),
            'password' => static::$password ??= Hash::make('password'),
        ]);
    }

    public function suspended(): static
    {
        return $this->state(['status' => UserStatus::Suspended]);
    }
}
