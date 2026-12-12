<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\DatabaseNotification;

/** The signed-in user's in-app inbox (ADR 0009). */
class NotificationController extends Controller
{
    /** GET /api/v1/notifications — newest first, 30 per page, with the unread count. */
    public function index(Request $request): JsonResponse
    {
        $page = $request->user()->notifications()->latest()->paginate(30);

        return response()->json([
            'data' => collect($page->items())->map(fn (DatabaseNotification $n) => self::present($n))->values(),
            'meta' => [
                'unread_count' => $request->user()->unreadNotifications()->count(),
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
            ],
        ]);
    }

    /** GET /api/v1/notifications/unread-count — cheap, for the bell badge. */
    public function unreadCount(Request $request): JsonResponse
    {
        return response()->json(['data' => ['unread_count' => $request->user()->unreadNotifications()->count()]]);
    }

    /** POST /api/v1/notifications/{id}/read */
    public function read(Request $request, string $id): JsonResponse
    {
        $notification = $request->user()->notifications()->whereKey($id)->firstOrFail();
        $notification->markAsRead();

        return response()->json(['data' => self::present($notification)]);
    }

    /** POST /api/v1/notifications/read-all */
    public function readAll(Request $request): JsonResponse
    {
        $request->user()->unreadNotifications()->update(['read_at' => now()]);

        return response()->json(['data' => ['unread_count' => 0]]);
    }

    /** @return array<string, mixed> */
    private static function present(DatabaseNotification $n): array
    {
        return [
            'id' => $n->id,
            'kind' => $n->data['kind'] ?? 'info',
            'title' => $n->data['title'] ?? '',
            'body' => $n->data['body'] ?? '',
            'booking_id' => $n->data['booking_id'] ?? null,
            'read_at' => $n->read_at?->toIso8601String(),
            'created_at' => $n->created_at->toIso8601String(),
        ];
    }
}
