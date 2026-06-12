<?php

declare(strict_types=1);

namespace ProfExcellent\Services;

/**
 * Aligne les rôles JWT « école » (legacy) avec les contrôles v2 basés sur `admin`.
 *
 * - Jetons legacy : `school_admin` = directeur / admin du centre.
 * - Jetons plateforme : `super_admin` doit pouvoir agir quand la route exige `admin`.
 */
final class RolePolicy
{
    /**
     * @param list<string> $allowedRoles rôles déclarés sur la route (ex. admin, prof)
     * @return list<string>
     */
    public static function expandAllowed(array $allowedRoles): array
    {
        $lower = array_map(
            static fn (string $r): string => strtolower(trim($r)),
            $allowedRoles
        );
        $out = $lower;
        if (in_array('admin', $lower, true)) {
            $out[] = 'school_admin';
            $out[] = 'super_admin';
        }

        return array_values(array_unique($out));
    }

    /**
     * @param list<string> $allowedRoles
     */
    public static function isAllowed(string $userRole, array $allowedRoles): bool
    {
        $r = strtolower(trim($userRole));
        if ($r === 'teacher') {
            $r = 'prof';
        }

        return in_array($r, self::expandAllowed($allowedRoles), true);
    }
}
