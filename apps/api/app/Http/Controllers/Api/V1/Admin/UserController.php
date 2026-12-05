<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class UserController extends Controller
{
    /** GET /api/v1/admin/users?role=&status=&q= */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'role' => ['nullable', Rule::enum(UserRole::class)],
            'status' => ['nullable', Rule::enum(UserStatus::class)],
            'q' => ['nullable', 'string', 'max:100'],
        ]);

        $users = User::with('customerProfile', 'supplierProfile')
            ->when($request->query('role'), fn ($q, $role) => $q->where('role', $role))
            ->when($request->query('status'), fn ($q, $status) => $q->where('status', $status))
            ->when($request->query('q'), function ($q, $term) {
                $like = '%'.addcslashes($term, '%_\\').'%';
                $q->where(fn ($w) => $w->where('name', 'ilike', $like)->orWhere('phone', 'ilike', $like)->orWhere('email', 'ilike', $like));
            })
            ->latest()->paginate(25);

        return UserResource::collection($users);
    }

    /** PATCH /api/v1/admin/users/{user}/status — suspend or reactivate; suspending revokes all tokens. */
    public function updateStatus(Request $request, User $user): UserResource|JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::enum(UserStatus::class)],
            'reason' => ['required_if:status,suspended', 'nullable', 'string', 'max:500'],
        ]);

        if ($user->is($request->user())) {
            return response()->json(['message' => 'You cannot change your own status.'], 409);
        }

        $from = $user->status->value;
        $user->update(['status' => $data['status']]);
        if ($user->status === UserStatus::Suspended) {
            $user->tokens()->delete();
        }
        AuditLog::record($request->user(), 'user.status_changed', $user, array_filter([
            'from' => $from, 'to' => $data['status'], 'reason' => $data['reason'] ?? null,
        ]));

        return UserResource::make($user->load('customerProfile', 'supplierProfile'));
    }
}
