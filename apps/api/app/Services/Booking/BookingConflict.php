<?php

namespace App\Services\Booking;

use Illuminate\Http\JsonResponse;
use RuntimeException;

/** A booking action that the booking's current state does not allow. Renders as JSON, in the request's language. */
class BookingConflict extends RuntimeException
{
    public function __construct(string $message, public readonly int $status = 409, public readonly ?string $field = null)
    {
        parent::__construct($message);
    }

    public function render(): JsonResponse
    {
        $message = __($this->getMessage());
        $body = ['message' => $message];
        if ($this->field) {
            $body['errors'] = [$this->field => [$message]];
        }

        return response()->json($body, $this->status);
    }
}
