<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

use ProfExcellent\Services\JwtService;

final class JwtMiddleware
{
    public static function handle(Request $request): void
    {
        $token = $request->bearerToken();
        if ($token === null || $token === '') {
            Response::error('Missing or invalid Authorization header', 401);
        }
        try {
            $payload = JwtService::decodeAccess($token);
        } catch (\Throwable) {
            Response::error('Invalid or expired token', 401);
        }
        $request->user = $payload;
        $role = (string) ($payload->role ?? '');
        $claimSchool = isset($payload->school_id) && $payload->school_id !== null
            ? (int) $payload->school_id
            : null;
        $headerSchool = $request->schoolIdHeader();

        // v2 APIs use role-based JWT only, without x-school-id tenancy header.
        if (str_starts_with($request->path, '/api/v2/')) {
            $request->effectiveSchoolId = $claimSchool;

            return;
        }

        // Teacher panel + student/parent companion APIs (JWT roles prof / etudiant / parent)
        if (
            str_starts_with($request->path, '/api/teacher/')
            || str_starts_with($request->path, '/api/student/')
            || str_starts_with($request->path, '/api/parent/')
        ) {
            $request->effectiveSchoolId = $claimSchool;

            return;
        }

        // Platform-wide super-admin API: no tenant header required.
        if (str_starts_with($request->path, '/api/super-admin') && $role === 'super_admin') {
            $request->effectiveSchoolId = $headerSchool;

            return;
        }

        if ($role === 'super_admin') {
            if ($headerSchool === null) {
                Response::error('x-school-id header required for this resource', 400);
            }
            $request->effectiveSchoolId = $headerSchool;
        } else {
            if ($claimSchool === null) {
                Response::error('Token missing school context', 403);
            }
            if ($headerSchool === null) {
                Response::error('x-school-id header required', 400);
            }
            if ($headerSchool !== $claimSchool) {
                Response::error('x-school-id does not match token', 403);
            }
            $request->effectiveSchoolId = $claimSchool;
        }
    }
}
