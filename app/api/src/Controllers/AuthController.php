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

final class AuthController
{
    public function login(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'email' => 'required|email',
            'password' => 'required|min:1',
            'school_id' => 'int',
        ]);
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        $password = (string) $body['password'];
        $schoolId = isset($body['school_id']) && $body['school_id'] !== '' && $body['school_id'] !== null
            ? (int) $body['school_id']
            : null;

        $pdo = Database::pdo();
        $user = AuthLoginService::findUserForLogin($pdo, $email, $schoolId);
        if (!$user) {
            Response::error('Invalid credentials', 401);
        }
        AuthLoginService::assertLoginAllowed($user, 'Invalid credentials');
        if (!AuthLoginService::verifyPassword($password, $user)) {
            Response::error('Invalid credentials', 401);
        }

        $this->issueTokensResponse($pdo, AuthLoginService::normalizeUserRow($user));
    }

    public function register(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'email' => 'required|email',
            'password' => 'required|min:8',
            'name' => 'required|min:2',
            'school_id' => 'required|int',
        ]);
        if (isset($body['role']) && $body['role'] !== '') {
            foreach (Validator::validate($body, [
                'role' => 'in:school_admin,teacher,parent,staff',
            ]) as $field => $msgs) {
                foreach ($msgs as $m) {
                    $errors[$field][] = $m;
                }
            }
        }
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        $password = (string) $body['password'];
        $name = trim((string) $body['name']);
        $schoolId = (int) $body['school_id'];
        $role = (string) ($body['role'] ?? 'school_admin');
        if (!in_array($role, ['school_admin', 'teacher', 'parent', 'staff'], true)) {
            $role = 'school_admin';
        }

        $pdo = Database::pdo();
        $chk = $pdo->prepare('SELECT id FROM schools WHERE id = ?');
        $chk->execute([$schoolId]);
        if (!$chk->fetch()) {
            Response::error('School not found', 404);
        }

        $exists = $pdo->prepare('SELECT id FROM users WHERE email = ? AND school_id = ?');
        $exists->execute([$email, $schoolId]);
        if ($exists->fetch()) {
            Response::error('Email already registered for this school', 409);
        }

        $hash = password_hash($password, PASSWORD_BCRYPT);
        $ins = $pdo->prepare(
            'INSERT INTO users (school_id, email, password_hash, name, role, status)
             VALUES (?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([$schoolId, $email, $hash, $name, $role, 'active']);
        $userId = (int) $pdo->lastInsertId();

        $user = [
            'id' => $userId,
            'school_id' => $schoolId,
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
            'SELECT rt.user_id, rt.expires_at, rt.revoked_at, u.school_id, u.email, u.role, u.status, u.name
             FROM refresh_tokens rt
             INNER JOIN users u ON u.id = rt.user_id
             WHERE rt.token_hash = ?'
        );
        $st->execute([$hash]);
        $row = $st->fetch();
        if (!$row || $row['revoked_at'] !== null) {
            Response::error('Invalid refresh token', 401);
        }
        if (strtotime($row['expires_at']) < time()) {
            Response::error('Refresh token expired', 401);
        }
        $stRow = (string) ($row['status'] ?? '');
        if (!in_array($stRow, ['active', 'pending_approval'], true)) {
            Response::error('Account not active', 403);
        }

        $pdo->prepare('UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = ?')->execute([$hash]);

        $user = [
            'id' => (int) $row['user_id'],
            'school_id' => $row['school_id'] !== null ? (int) $row['school_id'] : null,
            'email' => $row['email'],
            'password_hash' => '',
            'name' => $row['name'],
            'role' => $row['role'],
            'status' => $row['status'],
        ];
        $this->issueTokensResponse($pdo, $user);
    }

    public function forgotPassword(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'email' => 'required|email',
            'school_id' => 'int',
        ]);
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        $schoolId = isset($body['school_id']) && $body['school_id'] !== '' && $body['school_id'] !== null
            ? (int) $body['school_id']
            : null;

        $pdo = Database::pdo();
        if ($schoolId !== null) {
            $u = $pdo->prepare('SELECT id FROM users WHERE email = ? AND school_id = ?');
            $u->execute([$email, $schoolId]);
        } else {
            $u = $pdo->prepare('SELECT id FROM users WHERE email = ? AND school_id IS NULL');
            $u->execute([$email]);
        }
        if (!$u->fetch()) {
            // Do not reveal existence
            Response::success(['message' => 'If an account exists, an OTP was sent.']);
            return;
        }

        $len = (int) ($_ENV['OTP_LENGTH'] ?? 6);
        $len = max(4, min(8, $len));
        $otp = '';
        for ($i = 0; $i < $len; $i++) {
            $otp .= (string) random_int(0, 9);
        }
        $hash = hash('sha256', $otp);
        $ttl = (int) ($_ENV['OTP_TTL_MINUTES'] ?? 15);
        $expires = (new \DateTimeImmutable())->modify("+{$ttl} minutes")->format('Y-m-d H:i:s');

        $pdo->prepare(
            'INSERT INTO password_reset_otps (email, school_id, otp_hash, expires_at) VALUES (?, ?, ?, ?)'
        )->execute([$email, $schoolId, $hash, $expires]);

        $debug = filter_var($_ENV['APP_DEBUG'] ?? 'false', FILTER_VALIDATE_BOOLEAN);
        $data = ['message' => 'If an account exists, an OTP was sent.'];
        if ($debug) {
            $data['debug_otp'] = $otp;
        }
        Response::success($data);
    }

    public function verifyOtp(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'email' => 'required|email',
            'otp' => 'required|min:4',
            'new_password' => 'required|min:8',
            'school_id' => 'int',
        ]);
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        $otp = (string) $body['otp'];
        $newPassword = (string) $body['new_password'];
        $schoolId = isset($body['school_id']) && $body['school_id'] !== '' && $body['school_id'] !== null
            ? (int) $body['school_id']
            : null;

        $hash = hash('sha256', $otp);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT id FROM password_reset_otps
             WHERE email = ? AND (school_id <=> ?) AND otp_hash = ? AND consumed_at IS NULL
             ORDER BY id DESC LIMIT 1'
        );
        $st->execute([$email, $schoolId, $hash]);
        $otpRow = $st->fetch();
        if (!$otpRow) {
            Response::error('Invalid or expired OTP', 400);
        }

        $id = (int) $otpRow['id'];
        $chk = $pdo->prepare('SELECT expires_at FROM password_reset_otps WHERE id = ?');
        $chk->execute([$id]);
        $exp = $chk->fetchColumn();
        if ($exp && strtotime((string) $exp) < time()) {
            Response::error('Invalid or expired OTP', 400);
        }

        if ($schoolId !== null) {
            $u = $pdo->prepare('SELECT id FROM users WHERE email = ? AND school_id = ?');
            $u->execute([$email, $schoolId]);
        } else {
            $u = $pdo->prepare('SELECT id FROM users WHERE email = ? AND school_id IS NULL');
            $u->execute([$email]);
        }
        $userRow = $u->fetch();
        if (!$userRow) {
            Response::error('Invalid or expired OTP', 400);
        }
        $userId = (int) $userRow['id'];

        $newHash = password_hash($newPassword, PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')->execute([$newHash, $userId]);
        $pdo->prepare('UPDATE password_reset_otps SET consumed_at = NOW() WHERE id = ?')->execute([$id]);
        $pdo->prepare('UPDATE refresh_tokens SET revoked_at = NOW() WHERE user_id = ?')->execute([$userId]);

        Response::success(['message' => 'Password updated. You can sign in with the new password.']);
    }

    public function social(Request $request): void
    {
        $provider = strtolower($request->routeParams['provider'] ?? '');
        if (!in_array($provider, ['google', 'facebook', 'apple'], true)) {
            Response::error('Unsupported provider', 400);
        }

        $body = $request->json();
        $errors = Validator::validate($body, [
            'school_id' => 'int',
        ]);
        Validator::failIfAny($errors);

        $schoolId = isset($body['school_id']) && $body['school_id'] !== '' && $body['school_id'] !== null
            ? (int) $body['school_id']
            : null;

        $email = null;
        $providerUserId = null;
        $name = (string) ($body['name'] ?? 'User');

        if ($provider === 'google') {
            $idToken = (string) ($body['id_token'] ?? '');
            if ($idToken === '') {
                Response::error('id_token required for Google', 422);
            }
            $verified = $this->verifyGoogleIdToken($idToken);
            if ($verified === null) {
                Response::error('Invalid Google token', 401);
            }
            $email = strtolower((string) ($verified['email'] ?? ''));
            $providerUserId = (string) ($verified['sub'] ?? '');
            $name = (string) ($verified['name'] ?? $name);
        } elseif ($provider === 'facebook') {
            $access = (string) ($body['access_token'] ?? '');
            if ($access === '') {
                Response::error('access_token required for Facebook', 422);
            }
            $verified = $this->verifyFacebookToken($access);
            if ($verified === null) {
                Response::error('Invalid Facebook token', 401);
            }
            $providerUserId = (string) ($verified['id'] ?? '');
            $email = strtolower((string) ($verified['email'] ?? ''));
            $name = (string) ($verified['name'] ?? $name);
        } else {
            Response::error('Apple sign-in: provide id_token and use server-side Apple validation in production', 501);
        }

        if ($email === '' || $providerUserId === '') {
            Response::error('Could not resolve identity from provider', 400);
        }

        $pdo = Database::pdo();
        $soc = $pdo->prepare(
            'SELECT user_id FROM user_social_accounts WHERE provider = ? AND provider_user_id = ?'
        );
        $soc->execute([$provider, $providerUserId]);
        $link = $soc->fetch();

        if ($link) {
            $uid = (int) $link['user_id'];
            $st = $pdo->prepare('SELECT id, school_id, email, password_hash, name, role, status FROM users WHERE id = ?');
            $st->execute([$uid]);
            $user = $st->fetch();
            if (!$user || !in_array((string) ($user['status'] ?? ''), ['active', 'pending_approval'], true)) {
                Response::error('Account not available', 403);
            }
            if ($schoolId !== null && $user['school_id'] !== null && (int) $user['school_id'] !== $schoolId) {
                Response::error('School mismatch for this social account', 403);
            }
            $this->issueTokensResponse($pdo, $user);
            return;
        }

        if ($schoolId === null) {
            Response::error('school_id required for first-time social sign-up', 422);
        }
        $chk = $pdo->prepare('SELECT id FROM schools WHERE id = ?');
        $chk->execute([$schoolId]);
        if (!$chk->fetch()) {
            Response::error('School not found', 404);
        }

        $exists = $pdo->prepare('SELECT id, school_id, email, password_hash, name, role, status FROM users WHERE email = ? AND school_id = ?');
        $exists->execute([$email, $schoolId]);
        $user = $exists->fetch();
        if ($user) {
            $pdo->prepare(
                'INSERT INTO user_social_accounts (user_id, provider, provider_user_id) VALUES (?, ?, ?)'
            )->execute([(int) $user['id'], $provider, $providerUserId]);
            $this->issueTokensResponse($pdo, $user);
            return;
        }

        $randomPass = bin2hex(random_bytes(16));
        $hash = password_hash($randomPass, PASSWORD_BCRYPT);
        $role = (string) ($body['role'] ?? 'parent');
        if (!in_array($role, ['school_admin', 'teacher', 'parent', 'staff'], true)) {
            $role = 'parent';
        }
        $ins = $pdo->prepare(
            'INSERT INTO users (school_id, email, password_hash, name, role, status)
             VALUES (?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([$schoolId, $email, $hash, $name, $role, 'active']);
        $userId = (int) $pdo->lastInsertId();
        $pdo->prepare(
            'INSERT INTO user_social_accounts (user_id, provider, provider_user_id) VALUES (?, ?, ?)'
        )->execute([$userId, $provider, $providerUserId]);

        $user = [
            'id' => $userId,
            'school_id' => $schoolId,
            'email' => $email,
            'password_hash' => $hash,
            'name' => $name,
            'role' => $role,
            'status' => 'active',
        ];
        $this->issueTokensResponse($pdo, $user);
    }

    /**
     * @param array<string, mixed> $user row from users
     */
    private function issueTokensResponse(PDO $pdo, array $user): void
    {
        $userId = (int) $user['id'];
        $schoolId = $user['school_id'] !== null ? (int) $user['school_id'] : null;
        $access = JwtService::issueAccess([
            'sub' => $userId,
            'school_id' => $schoolId,
            'role' => (string) $user['role'],
            'email' => (string) $user['email'],
        ]);

        $refreshPlain = JwtService::randomRefreshToken();
        $refreshHash = JwtService::hashRefresh($refreshPlain);
        $exp = (new \DateTimeImmutable())->modify('+' . JwtService::refreshTtl() . ' seconds')->format('Y-m-d H:i:s');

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
                'school_id' => $schoolId,
                'email' => $user['email'],
                'name' => $user['name'],
                'role' => $user['role'],
            ],
        ]);
    }

    /** @return array<string, mixed>|null */
    private function verifyGoogleIdToken(string $idToken): ?array
    {
        $url = 'https://oauth2.googleapis.com/tokeninfo?id_token=' . rawurlencode($idToken);
        $ctx = stream_context_create(['http' => ['timeout' => 10]]);
        $raw = @file_get_contents($url, false, $ctx);
        if ($raw === false) {
            return null;
        }
        $data = json_decode($raw, true);
        if (!is_array($data)) {
            return null;
        }
        $auds = $_ENV['GOOGLE_CLIENT_IDS'] ?? '';
        if ($auds !== '') {
            $allowed = array_map('trim', explode(',', $auds));
            $aud = (string) ($data['aud'] ?? '');
            if (!in_array($aud, $allowed, true)) {
                return null;
            }
        }
        return $data;
    }

    /** @return array<string, mixed>|null */
    private function verifyFacebookToken(string $accessToken): ?array
    {
        $appId = $_ENV['FACEBOOK_APP_ID'] ?? '';
        $appSecret = $_ENV['FACEBOOK_APP_SECRET'] ?? '';
        $url = 'https://graph.facebook.com/me?fields=id,name,email&access_token=' . rawurlencode($accessToken);
        $ctx = stream_context_create(['http' => ['timeout' => 10]]);
        $raw = @file_get_contents($url, false, $ctx);
        if ($raw === false) {
            return null;
        }
        $data = json_decode($raw, true);
        if (!is_array($data) || empty($data['id'])) {
            return null;
        }
        if ($appId !== '' && $appSecret !== '') {
            $debugUrl = 'https://graph.facebook.com/debug_token?input_token=' . rawurlencode($accessToken)
                . '&access_token=' . rawurlencode($appId . '|' . $appSecret);
            $dbg = @file_get_contents($debugUrl, false, $ctx);
            if ($dbg === false) {
                return null;
            }
            $dj = json_decode($dbg, true);
            $valid = $dj['data']['is_valid'] ?? false;
            if (!$valid) {
                return null;
            }
        }
        return $data;
    }
}
