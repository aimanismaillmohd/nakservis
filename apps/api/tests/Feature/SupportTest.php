<?php

namespace Tests\Feature;

use Tests\TestCase;

class SupportTest extends TestCase
{
    public function test_support_contact_comes_from_settings_and_is_public(): void
    {
        config(['support.phone' => '+60123456789', 'support.email' => 'help@example.test', 'support.hours' => 'Mon–Sat, 9 am – 6 pm']);

        $this->getJson('/api/v1/support')->assertOk()->assertExactJson(['data' => [
            'phone' => '+60123456789',
            'whatsapp_url' => 'https://wa.me/60123456789',
            'email' => 'help@example.test',
            'hours' => 'Mon–Sat, 9 am – 6 pm',
        ]]);
    }

    public function test_missing_or_invalid_values_are_hidden(): void
    {
        config(['support.phone' => '0123', 'support.email' => 'not-an-email', 'support.hours' => '']);

        $this->getJson('/api/v1/support')->assertOk()->assertExactJson(['data' => [
            'phone' => null, 'whatsapp_url' => null, 'email' => null, 'hours' => null,
        ]]);
    }
}
