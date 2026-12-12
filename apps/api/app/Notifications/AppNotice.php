<?php

namespace App\Notifications;

use Illuminate\Notifications\Notification;

/**
 * One message in a user's in-app inbox: what happened, and which booking it is about.
 * Stored with the database channel; a push channel can be added here once Firebase is set up (ADR 0008).
 */
class AppNotice extends Notification
{
    public function __construct(
        public readonly string $kind,
        public readonly string $title,
        public readonly string $body,
        public readonly ?string $bookingId = null,
    ) {}

    /** @return list<string> */
    public function via(object $notifiable): array
    {
        return ['database'];
    }

    /** @return array<string, mixed> */
    public function toArray(object $notifiable): array
    {
        return [
            'kind' => $this->kind,
            'title' => $this->title,
            'body' => $this->body,
            'booking_id' => $this->bookingId,
        ];
    }
}
