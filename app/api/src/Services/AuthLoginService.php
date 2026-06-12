<?php

declare(strict_types=1);

namespace ProfExcellent\Services;

use PDO;
use ProfExcellent\Core\Response;

/**
 * Shared login helpers for legacy (/api/auth) and v2 (/api/v2/auth) endpoints.
 *
 * Supports hybrid `users` schemas (password_hash vs password, name vs nom/prenom).
 */
final class AuthLoginService
{
    /** Roles allowed to sign in through the public login endpoints. */
    private const ALLOWED_ROLES = [
        'admin',
        'super_admin',
        'prof',
        'etudiant',
        'parent',
        'school_admin',
        'teacher',
        'student',
        'staff',
    ];

    /**
     * @return array<string, mixed>|null normalized user row
     */
    public static function findUserForLogin(PDO $pdo, string $email, ?int $schoolId = null): ?array
    {
        if ($schoolId !== null) {
            $st = $pdo->prepare('SELECT * FROM users WHERE email = ? AND school_id = ? LIMIT 1');
            $st->execute([$email, $schoolId]);
            $user = $st->fetch();

            return $user ?: null;
        }

        $st = $pdo->prepare(
            'SELECT * FROM users WHERE email = ?
             ORDER BY
               CASE
                 WHEN LOWER(role) IN ("admin", "super_admin") THEN 0
                 WHEN school_id IS NULL THEN 1
                 ELSE 2
               END,
               id ASC
             LIMIT 1'
        );
        $st->execute([$email]);
        $user = $st->fetch();

        return $user ?: null;
    }

  /**
     * @param array<string, mixed> $user
     */
    public static function passwordHashFromRow(array $user): string
    {
        foreach (['password_hash', 'password'] as $column) {
            if (!empty($user[$column])) {
                return (string) $user[$column];
            }
        }

        return '';
    }

    /**
     * @param array<string, mixed> $user
     */
    public static function displayNameFromRow(array $user): string
    {
        $name = trim((string) ($user['name'] ?? ''));
        if ($name !== '') {
            return $name;
        }

        $prenom = trim((string) ($user['prenom'] ?? ''));
        $nom = trim((string) ($user['nom'] ?? ''));
        $full = trim($prenom . ' ' . $nom);
        if ($full !== '') {
            return $full;
        }

        return trim((string) ($user['email'] ?? 'User'));
    }

    /**
     * @param array<string, mixed> $user
     */
    public static function isActiveAccount(array $user): bool
    {
        return in_array((string) ($user['status'] ?? ''), ['active', 'pending_approval'], true);
    }

    /**
     * @param array<string, mixed> $user
     */
    public static function isLoginRoleAllowed(array $user): bool
    {
        $role = strtolower(trim((string) ($user['role'] ?? '')));
        if ($role === 'teacher') {
            $role = 'prof';
        }
        if ($role === 'student') {
            $role = 'etudiant';
        }

        return $role !== '' && in_array($role, self::ALLOWED_ROLES, true);
    }

    /**
     * @param array<string, mixed> $user
     */
    public static function assertLoginAllowed(array $user, string $invalidCredentialsMessage = 'Invalid credentials'): void
    {
        if (!self::isActiveAccount($user)) {
            Response::error($invalidCredentialsMessage, 401);
        }
        if (!self::isLoginRoleAllowed($user)) {
            Response::error($invalidCredentialsMessage, 401);
        }
    }

    /**
     * @param array<string, mixed> $user
     */
    public static function verifyPassword(string $password, array $user): bool
    {
        $hash = self::passwordHashFromRow($user);
        if ($hash === '') {
            return false;
        }

        return password_verify($password, $hash);
    }

    /**
     * Normalizes a users row for token issuance.
     *
     * @param array<string, mixed> $user
     * @return array<string, mixed>
     */
    public static function normalizeUserRow(array $user): array
    {
        $user['name'] = self::displayNameFromRow($user);

        return $user;
    }
}
