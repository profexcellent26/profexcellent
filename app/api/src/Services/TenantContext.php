<?php

declare(strict_types=1);

namespace ProfExcellent\Services;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class TenantContext
{
    public static function schoolId(Request $request): int
    {
        $id = $request->effectiveSchoolId;
        if ($id === null || $id < 1) {
            Response::error('School context missing', 400);
        }
        return $id;
    }

    public static function userId(Request $request): int
    {
        $sub = $request->user->sub ?? null;
        if (!is_numeric($sub)) {
            Response::error('Invalid token subject', 401);
        }
        return (int) $sub;
    }

    public static function role(Request $request): string
    {
        return (string) ($request->user->role ?? '');
    }

    public static function assertRole(Request $request, array $allowed): void
    {
        $r = self::role($request);
        if (!RolePolicy::isAllowed($r, $allowed)) {
            Response::error('Forbidden', 403);
        }
    }
}
