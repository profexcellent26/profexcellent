<?php

declare(strict_types=1);

namespace ProfExcellent\Middleware;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Services\RolePolicy;

final class RoleMiddleware
{
    /**
     * @param list<string> $allowedRoles
     */
    public static function handle(Request $request, array $allowedRoles): void
    {
        if ($request->user === null) {
            Response::error('Unauthorized', 401);
        }

        $role = strtolower((string) ($request->user->role ?? ''));
        if ($role === '' || !RolePolicy::isAllowed($role, $allowedRoles)) {
            Response::error('Forbidden', 403);
        }
    }
}
