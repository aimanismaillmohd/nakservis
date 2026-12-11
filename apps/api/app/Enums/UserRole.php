<?php

namespace App\Enums;

enum UserRole: string
{
    case Customer = 'customer';
    case Supplier = 'supplier';
    case Admin = 'admin';
}
