<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\AuthLoginService;
use ProfExcellent\Services\JwtService;

final class AuthV2Controller
{
    public function login(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'email' => 'required|email',
            'password' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        $password = (string) $body['password'];

        $pdo = Database::pdo();
        $user = AuthLoginService::findUserForLogin($pdo, $email);
        if (!$user) {
            Response::error('Identifiants invalides', 401);
        }
        AuthLoginService::assertLoginAllowed($user, 'Identifiants invalides');
        if (!AuthLoginService::verifyPassword($password, $user)) {
            Response::error('Identifiants invalides', 401);
        }

        $this->issueTokensResponse($pdo, AuthLoginService::normalizeUserRow($user));
    }

    public function register(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'name' => 'required|min:2',
            'email' => 'required|email',
            'password' => 'required|min:8',
            'role' => 'required|in:admin,prof,etudiant,parent',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $email = strtolower(trim((string) $body['email']));
        $exists = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
        $exists->execute([$email]);
        if ($exists->fetch()) {
            Response::error('Email déjà utilisé', 409);
        }

        $hash = password_hash((string) $body['password'], PASSWORD_BCRYPT);
        $role = (string) $body['role'];
        $name = trim((string) $body['name']);
        $ins = $pdo->prepare(
            'INSERT INTO users (school_id, email, password_hash, name, role, status)
             VALUES (?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([null, $email, $hash, $name, $role, 'active']);

        $id = (int) $pdo->lastInsertId();
        $user = [
            'id' => $id,
            'school_id' => null,
            'email' => $email,
            'password_hash' => $hash,
            'name' => $name,
            'role' => $role,
            'status' => 'active',
        ];
        $this->issueTokensResponse($pdo, $user);
    }

    public function refresh(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'refresh_token' => 'required|min:10',
        ]);
        Validator::failIfAny($errors);

        $plain = (string) $body['refresh_token'];
        $hash = JwtService::hashRefresh($plain);

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT rt.user_id, rt.expires_at, rt.revoked_at, u.email, u.name, u.role, u.status, u.school_id
             FROM refresh_tokens rt
             INNER JOIN users u ON u.id = rt.user_id
             WHERE rt.token_hash = ?
             LIMIT 1'
        );
        $st->execute([$hash]);
        $row = $st->fetch();

        if (!$row || $row['revoked_at'] !== null) {
            Response::error('Refresh token invalide', 401);
        }
        if (strtotime((string) $row['expires_at']) < time()) {
            Response::error('Refresh token expiré', 401);
        }
        $stRow = (string) ($row['status'] ?? '');
        if (!in_array($stRow, ['active', 'pending_approval'], true)) {
            Response::error('Compte inactif', 403);
        }

        $pdo->prepare('UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = ?')->execute([$hash]);

        $user = [
            'id' => (int) $row['user_id'],
            'school_id' => $row['school_id'] !== null && $row['school_id'] !== '' ? (int) $row['school_id'] : null,
            'email' => $row['email'],
            'password_hash' => '',
            'name' => (string) ($row['name'] ?? ''),
            'role' => $row['role'],
            'status' => $row['status'],
        ];
        $this->issueTokensResponse($pdo, $user);
    }

    /**
     * @param array<string, mixed> $user
     */
    private function issueTokensResponse(PDO $pdo, array $user): void
    {
        $userId = (int) $user['id'];
        $schoolId = isset($user['school_id']) && $user['school_id'] !== null && $user['school_id'] !== ''
            ? (int) $user['school_id']
            : null;
        $access = JwtService::issueAccess([
            'sub' => $userId,
            'school_id' => $schoolId,
            'role' => (string) $user['role'],
            'email' => (string) $user['email'],
        ]);

        $refreshPlain = JwtService::randomRefreshToken();
        $refreshHash = JwtService::hashRefresh($refreshPlain);
        $exp = (new \DateTimeImmutable())
            ->modify('+' . JwtService::refreshTtl() . ' seconds')
            ->format('Y-m-d H:i:s');

        $pdo->prepare(
            'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES (?, ?, ?)'
        )->execute([$userId, $refreshHash, $exp]);

        Response::success([
            'access_token' => $access,
            'refresh_token' => $refreshPlain,
            'token_type' => 'Bearer',
            'expires_in' => JwtService::accessTtl(),
            'user' => [
                'id' => $userId,
                'name' => (string) ($user['name'] ?? ''),
                'email' => (string) $user['email'],
                'role' => (string) $user['role'],
            ],
        ]);
    }
}
