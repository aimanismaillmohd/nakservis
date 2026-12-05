<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class HealthCheckTest extends TestCase
{
    public function test_health_endpoint_reports_operational_when_database_is_connected(): void
    {
        config(['app.name' => 'NAKservis', 'app.version' => '1.0.0']);

        $this->getJson('/api/health')
            ->assertOk()
            ->assertExactJson([
                'application' => 'NAKservis',
                'status' => 'operational',
                'database' => 'connected',
                'version' => '1.0.0',
            ]);
    }

    public function test_health_endpoint_returns_503_when_database_is_unreachable(): void
    {
        DB::shouldReceive('connection->select')->andThrow(new \RuntimeException('down'));

        $this->getJson('/api/health')
            ->assertStatus(503)
            ->assertJson(['status' => 'degraded', 'database' => 'disconnected'])
            ->assertJsonMissing(['down']);
    }
}
