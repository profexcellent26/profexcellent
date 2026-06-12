<?php

declare(strict_types=1);

namespace ProfExcellent\Middleware;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

/**
 * Enforces JWT role === super_admin for /api/super-admin/* routes.
 * Must run after JwtMiddleware (request->user populated).
 */
final class SuperAdminMiddleware
{
    public static function handle(Request $request): void
    {
        $role = (string) ($request->user->role ?? '');
        if ($role !== 'super_admin') {
            Response::json([
                'success' => false,
                'message' => 'Forbidden',
                'errors' => (object) [],
            ], 403);
        }
    }
}
