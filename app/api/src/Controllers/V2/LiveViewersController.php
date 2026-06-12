<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class LiveViewersController
{
    private const ACTIVE_WINDOW_SECONDS = 60;

    /** @var \Redis|null */
    private static ?\Redis $redis = null;

    private function userId(Request $request): int
    {
        return (int) ($request->user->sub ?? 0);
    }

    private function schoolId(Request $request): int
    {
        return (int) ($request->effectiveSchoolId ?? 0);
    }

    private function normalizeStreamKey(string $raw): string
    {
        $k = strtolower(trim($raw));
        $k = preg_replace('/[^a-z0-9_-]/', '_', $k) ?? '';
        $k = trim($k, '_-');
        if ($k === '') {
            return '';
        }

        return substr($k, 0, 96);
    }

    /**
     * @return array{stream_key:string}
     */
    private function validateStreamBody(array $body): array
    {
        $errors = Validator::validate($body, [
            'stream_key' => 'required|min:2',
        ]);
        Validator::failIfAny($errors);

        $streamKey = $this->normalizeStreamKey((string) ($body['stream_key'] ?? ''));
        if ($streamKey === '') {
            Response::error('stream_key invalide', 422);
        }

        return ['stream_key' => $streamKey];
    }

    private function viewersSetKey(string $streamKey): string
    {
        return 'live:stream:' . $streamKey . ':viewers';
    }

    private function lastPingHashKey(string $streamKey): string
    {
        return 'live:stream:' . $streamKey . ':last_ping';
    }

    private function redisTtlSeconds(): int
    {
        return max(120, (int) ($_ENV['LIVE_VIEWERS_REDIS_TTL'] ?? 300));
    }

    private function redisEnabled(): bool
    {
        $raw = strtolower(trim((string) ($_ENV['LIVE_VIEWERS_REDIS_ENABLED'] ?? 'true')));
        return !in_array($raw, ['0', 'false', 'off', 'no'], true);
    }

    private function redis(): ?\Redis
    {
        if (!$this->redisEnabled()) {
            return null;
        }
        if (self::$redis instanceof \Redis) {
            return self::$redis;
        }
        if (!class_exists(\Redis::class)) {
            return null;
        }

        $host = trim((string) ($_ENV['LIVE_VIEWERS_REDIS_HOST'] ?? $_ENV['RATE_LIMIT_REDIS_HOST'] ?? ''));
        if ($host === '') {
            return null;
        }
        $port = (int) ($_ENV['LIVE_VIEWERS_REDIS_PORT'] ?? $_ENV['RATE_LIMIT_REDIS_PORT'] ?? 6379);
        $db = (int) ($_ENV['LIVE_VIEWERS_REDIS_DB'] ?? $_ENV['RATE_LIMIT_REDIS_DB'] ?? 0);
        $password = (string) ($_ENV['LIVE_VIEWERS_REDIS_PASSWORD'] ?? $_ENV['RATE_LIMIT_REDIS_PASSWORD'] ?? '');
        $timeout = (float) ($_ENV['LIVE_VIEWERS_REDIS_TIMEOUT'] ?? $_ENV['RATE_LIMIT_REDIS_TIMEOUT'] ?? 0.5);

        try {
            $r = new \Redis();
            if (!$r->connect($host, $port, $timeout)) {
                return null;
            }
            if ($password !== '') {
                $r->auth($password);
            }
            if ($db > 0) {
                $r->select($db);
            }
            self::$redis = $r;

            return self::$redis;
        } catch (\Throwable) {
            return null;
        }
    }

    private function updateRedisPresence(string $streamKey, int $userId, int $ts): void
    {
        $redis = $this->redis();
        if ($redis === null) {
            return;
        }
        $viewersKey = $this->viewersSetKey($streamKey);
        $pingKey = $this->lastPingHashKey($streamKey);
        $ttl = $this->redisTtlSeconds();
        $redis->multi();
        $redis->sAdd($viewersKey, (string) $userId);
        $redis->hSet($pingKey, (string) $userId, (string) $ts);
        $redis->expire($viewersKey, $ttl);
        $redis->expire($pingKey, $ttl);
        $redis->exec();
    }

    private function removeRedisPresence(string $streamKey, int $userId): void
    {
        $redis = $this->redis();
        if ($redis === null) {
            return;
        }
        $viewersKey = $this->viewersSetKey($streamKey);
        $pingKey = $this->lastPingHashKey($streamKey);
        $redis->multi();
        $redis->sRem($viewersKey, (string) $userId);
        $redis->hDel($pingKey, (string) $userId);
        $redis->exec();
    }

    private function logEvent(Request $request, string $event, string $streamKey, int $userId, array $extra = []): void
    {
        $payload = array_merge([
            'event' => $event,
            'request_id' => $request->requestId,
            'ip' => (string) ($request->server['REMOTE_ADDR'] ?? 'unknown'),
            'route' => $request->path,
            'status' => 200,
            'reason' => 'ok',
            'timestamp' => date('c'),
            'stream_key' => $streamKey,
            'user_id' => $userId,
        ], $extra);
        JsonLineLogger::write('live-viewers.log', $payload);
    }

    private function assertStreamExistsForSchool(\PDO $pdo, int $schoolId, string $streamKey): int
    {
        $st = $pdo->prepare('SELECT id FROM live_courses WHERE school_id = ? AND stream_key = ? LIMIT 1');
        $st->execute([$schoolId, $streamKey]);
        $id = (int) ($st->fetchColumn() ?: 0);
        if ($id < 1) {
            Response::error('Stream introuvable', 404);
        }

        return $id;
    }

    public function join(Request $request): void
    {
        $userId = $this->userId($request);
        if ($userId < 1) {
            Response::error('Unauthorized', 401);
        }
        $schoolId = $this->schoolId($request);
        if ($schoolId < 1) {
            Response::error('École manquante', 403);
        }
        $body = $request->json();
        $in = $this->validateStreamBody($body);
        $streamKey = $in['stream_key'];

        $pdo = Database::pdo();
        $this->assertStreamExistsForSchool($pdo, $schoolId, $streamKey);
        $now = date('Y-m-d H:i:s');
        $pdo->beginTransaction();
        try {
            // Prevent duplicate active sessions for same user/stream.
            $pdo->prepare(
                'UPDATE live_sessions
                 SET left_at = ?, last_ping = ?
                 WHERE user_id = ? AND stream_key = ? AND left_at IS NULL'
            )->execute([$now, $now, $userId, $streamKey]);

            $pdo->prepare(
                'INSERT INTO live_sessions (user_id, stream_key, joined_at, last_ping, left_at)
                 VALUES (?, ?, ?, ?, NULL)'
            )->execute([$userId, $streamKey, $now, $now]);

            $sessionId = (int) $pdo->lastInsertId();
            $pdo->commit();

            $ts = time();
            $this->updateRedisPresence($streamKey, $userId, $ts);
            $this->logEvent($request, 'live_join', $streamKey, $userId, ['session_id' => $sessionId]);

            Response::success([
                'session_id' => $sessionId,
                'stream_key' => $streamKey,
                'joined_at' => $now,
            ], 201);
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de rejoindre le live', 500);
        }
    }

    public function ping(Request $request): void
    {
        $userId = $this->userId($request);
        if ($userId < 1) {
            Response::error('Unauthorized', 401);
        }
        $schoolId = $this->schoolId($request);
        if ($schoolId < 1) {
            Response::error('École manquante', 403);
        }
        $body = $request->json();
        $in = $this->validateStreamBody($body);
        $streamKey = $in['stream_key'];
        $pdo = Database::pdo();
        $this->assertStreamExistsForSchool($pdo, $schoolId, $streamKey);
        $now = date('Y-m-d H:i:s');

        $st = $pdo->prepare(
            'UPDATE live_sessions
             SET last_ping = ?
             WHERE user_id = ? AND stream_key = ? AND left_at IS NULL'
        );
        $st->execute([$now, $userId, $streamKey]);

        $ts = time();
        $this->updateRedisPresence($streamKey, $userId, $ts);
        Response::success([
            'stream_key' => $streamKey,
            'last_ping' => $now,
            'active_session_found' => $st->rowCount() > 0,
        ]);
    }

    public function leave(Request $request): void
    {
        $userId = $this->userId($request);
        if ($userId < 1) {
            Response::error('Unauthorized', 401);
        }
        $schoolId = $this->schoolId($request);
        if ($schoolId < 1) {
            Response::error('École manquante', 403);
        }
        $body = $request->json();
        $in = $this->validateStreamBody($body);
        $streamKey = $in['stream_key'];
        $pdo = Database::pdo();
        $this->assertStreamExistsForSchool($pdo, $schoolId, $streamKey);
        $now = date('Y-m-d H:i:s');

        $st = $pdo->prepare(
            'UPDATE live_sessions
             SET left_at = ?, last_ping = ?
             WHERE user_id = ? AND stream_key = ? AND left_at IS NULL'
        );
        $st->execute([$now, $now, $userId, $streamKey]);

        $this->removeRedisPresence($streamKey, $userId);
        $this->logEvent($request, 'live_leave', $streamKey, $userId, ['closed_sessions' => $st->rowCount()]);
        Response::success([
            'stream_key' => $streamKey,
            'left_at' => $now,
            'closed_sessions' => $st->rowCount(),
        ]);
    }

    private function viewersCountFromMysql(string $streamKey): int
    {
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT COUNT(DISTINCT user_id) AS c
             FROM live_sessions
             WHERE stream_key = ?
               AND left_at IS NULL
               AND last_ping >= (NOW() - INTERVAL ? SECOND)'
        );
        $st->execute([$streamKey, self::ACTIVE_WINDOW_SECONDS]);

        return (int) ($st->fetchColumn() ?: 0);
    }

    /**
     * @return array{count:int,stale_removed:int,used_redis:bool}
     */
    private function viewersCountFromRedis(string $streamKey): array
    {
        $redis = $this->redis();
        if ($redis === null) {
            return ['count' => -1, 'stale_removed' => 0, 'used_redis' => false];
        }
        $viewersKey = $this->viewersSetKey($streamKey);
        $pingKey = $this->lastPingHashKey($streamKey);
        $users = $redis->sMembers($viewersKey);
        if (!is_array($users) || $users === []) {
            return ['count' => 0, 'stale_removed' => 0, 'used_redis' => true];
        }
        $timestamps = $redis->hMGet($pingKey, $users);
        if (!is_array($timestamps)) {
            return ['count' => -1, 'stale_removed' => 0, 'used_redis' => false];
        }
        $now = time();
        $threshold = $now - self::ACTIVE_WINDOW_SECONDS;
        $active = 0;
        $staleUsers = [];
        foreach ($users as $u) {
            $ts = (int) ($timestamps[$u] ?? 0);
            if ($ts >= $threshold) {
                ++$active;
            } else {
                $staleUsers[] = $u;
            }
        }
        if ($staleUsers !== []) {
            $redis->multi();
            $redis->sRem($viewersKey, ...$staleUsers);
            $redis->hDel($pingKey, ...$staleUsers);
            $redis->exec();
        }

        return ['count' => $active, 'stale_removed' => count($staleUsers), 'used_redis' => true];
    }

    public function viewersCount(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        if ($schoolId < 1) {
            Response::error('École manquante', 403);
        }
        $streamKey = $this->normalizeStreamKey((string) ($request->query['stream_key'] ?? ''));
        if ($streamKey === '') {
            Response::error('stream_key requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertStreamExistsForSchool($pdo, $schoolId, $streamKey);

        $redisResult = $this->viewersCountFromRedis($streamKey);
        $count = $redisResult['count'];
        $fallback = false;
        if ($count < 0) {
            $count = $this->viewersCountFromMysql($streamKey);
            $fallback = true;
        }
        Response::success([
            'stream_key' => $streamKey,
            'count' => $count,
            'active_window_sec' => self::ACTIVE_WINDOW_SECONDS,
            'used_redis' => !$fallback,
            'fallback_mysql' => $fallback,
            'stale_removed' => $redisResult['stale_removed'],
        ]);
    }

    public function cleanup(Request $request): void
    {
        $expected = trim((string) ($_ENV['LIVE_CRON_SECRET'] ?? ''));
        $provided = trim((string) ($request->query['secret'] ?? $request->header('X-Live-Cron-Secret') ?? ''));
        if ($expected === '' || !hash_equals($expected, $provided)) {
            Response::error('Forbidden', 403);
        }

        $redis = $this->redis();
        if ($redis === null) {
            Response::success(['ok' => true, 'used_redis' => false, 'cleaned' => 0]);
        }

        $cleaned = 0;
        $now = time();
        $threshold = $now - self::ACTIVE_WINDOW_SECONDS;
        $it = null;
        while (true) {
            $keys = $redis->scan($it, 'live:stream:*:viewers', 200);
            if (!is_array($keys)) {
                break;
            }
            foreach ($keys as $viewersKey) {
                $parts = explode(':', (string) $viewersKey);
                if (count($parts) < 4) {
                    continue;
                }
                $streamKey = $parts[2];
                $pingKey = $this->lastPingHashKey($streamKey);
                $users = $redis->sMembers((string) $viewersKey);
                if (!is_array($users) || $users === []) {
                    continue;
                }
                $pings = $redis->hMGet($pingKey, $users);
                if (!is_array($pings)) {
                    continue;
                }
                $stale = [];
                foreach ($users as $u) {
                    $ts = (int) ($pings[$u] ?? 0);
                    if ($ts < $threshold) {
                        $stale[] = $u;
                    }
                }
                if ($stale !== []) {
                    $redis->multi();
                    $redis->sRem((string) $viewersKey, ...$stale);
                    $redis->hDel($pingKey, ...$stale);
                    $redis->exec();
                    $cleaned += count($stale);
                }
            }
            if ($it === 0) {
                break;
            }
        }

        Response::success([
            'ok' => true,
            'used_redis' => true,
            'cleaned' => $cleaned,
            'active_window_sec' => self::ACTIVE_WINDOW_SECONDS,
        ]);
    }
}
