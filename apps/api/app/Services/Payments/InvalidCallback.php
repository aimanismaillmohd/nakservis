<?php

namespace App\Services\Payments;

use RuntimeException;

/** A payment notification whose signature or contents do not check out. */
class InvalidCallback extends RuntimeException {}
