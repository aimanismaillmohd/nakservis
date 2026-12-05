<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Infrastructure health check: Laravel runtime, routing, JSON and database.
 * Not a business transaction.
 */
class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $databaseConnected = $this->databaseIsConnected();

        return response()->json([
            'application' => config('app.name'),
            'status' => $databaseConnected ? 'operational' : 'degraded',
            'database' => $databaseConnected ? 'connected' : 'disconnected',
            'version' => config('app.version'),
        ], $databaseConnected ? 200 : 503);
    }

    private function databaseIsConnected(): bool
    {
        try {
            DB::connection()->select('select 1');

            return true;
        } catch (Throwable $e) {
            // Log details server-side only; never expose them in the response.
            Log::error('Health check: database unreachable', ['exception' => $e->getMessage()]);

            return false;
        }
    }
}
