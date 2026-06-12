<?php

declare(strict_types=1);

namespace ProfExcellent\Middleware;

use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Services\JwtService;

final class RateLimitMiddleware
{
    private const DEFAULT_BURST = 10;

    /** @var \Redis|null */
    private static ?\Redis $redis = null;

    public static function handle(Request $request, string $profile = 'default'): void
    {
        [$limit, $windowSec, $burst] = self::resolveProfile($profile);
        $ip = self::clientIp($request);
        $userId = self::resolveUserId($request);
        $scope = $profile !== '' ? $profile : 'default';
        $now = time();
        $subject = $userId !== null ? ($ip . '|u:' . $userId) : ($ip . '|anon');
        $key = sha1($scope . '|' . $subject);
        $capacity = $limit + $burst;
        $refillRate = $windowSec > 0 ? ($limit / $windowSec) : 0.0;
        if ($capacity < 1 || $refillRate <= 0) {
            return;
        }

        $state = self::readState($key);
        if ($state === null) {
            $state = [
                'tokens' => (float) $capacity,
                'last_refill' => (float) $now,
            ];
        }
        $tokens = (float) ($state['tokens'] ?? $capacity);
        $lastRefill = (float) ($state['last_refill'] ?? $now);
        if ($lastRefill > $now) {
            $lastRefill = (float) $now;
        }
        $elapsed = max(0.0, $now - $lastRefill);
        $tokens = min((float) $capacity, $tokens + ($elapsed * $refillRate));

        if ($tokens < 1.0) {
            $retryAfter = (int) ceil((1.0 - $tokens) / $refillRate);
            $retryAfter = max(1, $retryAfter);
            self::persistState($key, [
                'tokens' => $tokens,
                'last_refill' => (float) $now,
            ], max(1, (int) ceil(($capacity / $refillRate) + 1)));
            header('Retry-After: ' . $retryAfter);
            self::logBlocked($request, $ip, $scope, $limit, $windowSec, $retryAfter, $burst, $userId);
            Response::error('Too many requests', 429);
        }

        $tokens -= 1.0;
        self::persistState($key, [
            'tokens' => $tokens,
            'last_refill' => (float) $now,
        ], max(1, (int) ceil(($capacity / $refillRate) + 1)));
    }

    /**
     * @return array{0:int,1:int,2:int}
     */
    private static function resolveProfile(string $profile): array
    {
        if ($profile === 'verify_stream') {
            return [60, 60, self::DEFAULT_BURST];
        }

        // Backward compatible profile form: "limit,windowSec"
        if (preg_match('/^(\d+),(\d+)$/', $profile, $m) === 1) {
            $limit = max(1, (int) $m[1]);
            $window = max(1, (int) $m[2]);

            return [$limit, $window, self::DEFAULT_BURST];
        }

        // Optional extended form: "limit,windowSec,burst"
        if (preg_match('/^(\d+),(\d+),(\d+)$/', $profile, $m) === 1) {
            $limit = max(1, (int) $m[1]);
            $window = max(1, (int) $m[2]);
            $burst = max(0, (int) $m[3]);

            return [$limit, $window, $burst];
        }

        return [120, 60, self::DEFAULT_BURST];
    }

    private static function backend(): string
    {
        if (self::redisClient() !== null) {
            return 'redis';
        }
        if (function_exists('apcu_fetch') && (bool) ini_get('apc.enabled')) {
            return 'apcu';
        }

        return 'file';
    }

    /**
     * @return array{tokens:float,last_refill:float}|null
     */
    private static function readState(string $key): ?array
    {
        $storeKey = self::storeKey($key);
        $backend = self::backend();

        if ($backend === 'redis') {
            $raw = self::redisClient()?->get($storeKey);
            if (!is_string($raw) || trim($raw) === '') {
                return null;
            }
            $decoded = json_decode($raw, true);
            if (!is_array($decoded)) {
                return null;
            }

            return [
                'tokens' => (float) ($decoded['tokens'] ?? 0),
                'last_refill' => (float) ($decoded['last_refill'] ?? 0),
            ];
        }

        if ($backend === 'apcu') {
            $ok = false;
            $raw = apcu_fetch($storeKey, $ok);
            if (!$ok || !is_array($raw)) {
                return null;
            }

            return [
                'tokens' => (float) ($raw['tokens'] ?? 0),
                'last_refill' => (float) ($raw['last_refill'] ?? 0),
            ];
        }

        $file = self::storageDir() . '/' . $key . '.json';
        $fp = @fopen($file, 'c+');
        if ($fp === false) {
            return null;
        }
        try {
            if (!flock($fp, LOCK_EX)) {
                return null;
            }
            $raw = stream_get_contents($fp);
            if (!is_string($raw) || trim($raw) === '') {
                return null;
            }
            $decoded = json_decode($raw, true);
            if (!is_array($decoded)) {
                return null;
            }
            return [
                'tokens' => (float) ($decoded['tokens'] ?? 0),
                'last_refill' => (float) ($decoded['last_refill'] ?? 0),
            ];
        } finally {
            @flock($fp, LOCK_UN);
            @fclose($fp);
        }
    }

    /**
     * @param array{tokens:float,last_refill:float} $state
     */
    private static function persistState(string $key, array $state, int $ttlSec): void
    {
        $storeKey = self::storeKey($key);
        $backend = self::backend();
        if ($backend === 'redis') {
            $redis = self::redisClient();
            if ($redis !== null) {
                $redis->setex($storeKey, max(1, $ttlSec), (string) json_encode($state, JSON_UNESCAPED_UNICODE));
            }
            return;
        }
        if ($backend === 'apcu') {
            apcu_store($storeKey, $state, max(1, $ttlSec));
            return;
        }
        $file = self::storageDir() . '/' . $key . '.json';
        $fp = @fopen($file, 'c+');
        if ($fp === false) {
            return;
        }
        try {
            if (!flock($fp, LOCK_EX)) {
                return;
            }
            ftruncate($fp, 0);
            rewind($fp);
            fwrite($fp, (string) json_encode($state, JSON_UNESCAPED_UNICODE));
            fflush($fp);
            @touch($file, time());
        } finally {
            @flock($fp, LOCK_UN);
            @fclose($fp);
        }
    }

    private static function storeKey(string $key): string
    {
        return 'rate_limit:' . $key;
    }

    private static function redisClient(): ?\Redis
    {
        if (self::$redis instanceof \Redis) {
            return self::$redis;
        }
        if (!class_exists(\Redis::class)) {
            return null;
        }
        $host = trim((string) ($_ENV['RATE_LIMIT_REDIS_HOST'] ?? ''));
        if ($host === '') {
            return null;
        }
        $port = (int) ($_ENV['RATE_LIMIT_REDIS_PORT'] ?? 6379);
        $db = (int) ($_ENV['RATE_LIMIT_REDIS_DB'] ?? 0);
        $password = (string) ($_ENV['RATE_LIMIT_REDIS_PASSWORD'] ?? '');
        $timeout = (float) ($_ENV['RATE_LIMIT_REDIS_TIMEOUT'] ?? 0.5);
        try {
            $redis = new \Redis();
            $ok = $redis->connect($host, $port, $timeout);
            if (!$ok) {
                return null;
            }
            if ($password !== '') {
                $redis->auth($password);
            }
            if ($db > 0) {
                $redis->select($db);
            }
            self::$redis = $redis;
            return self::$redis;
        } catch (\Throwable) {
            return null;
        }
    }

    private static function storageDir(): string
    {
        $root = dirname(__DIR__, 2) . '/storage/rate-limits';
        if (!is_dir($root)) {
            @mkdir($root, 0755, true);
        }
        if (is_dir($root) && is_writable($root)) {
            return $root;
        }
        $fallback = rtrim(sys_get_temp_dir(), '/') . '/profexcellent-rate-limits';
        if (!is_dir($fallback)) {
            @mkdir($fallback, 0755, true);
        }

        return $fallback;
    }

    private static function clientIp(Request $request): string
    {
        $forwarded = trim((string) ($request->header('X-Forwarded-For') ?? ''));
        if ($forwarded !== '') {
            $parts = array_map('trim', explode(',', $forwarded));
            if ($parts !== [] && $parts[0] !== '') {
                return $parts[0];
            }
        }
        $realIp = trim((string) ($request->header('X-Real-IP') ?? ''));
        if ($realIp !== '') {
            return $realIp;
        }

        return (string) ($request->server['REMOTE_ADDR'] ?? 'unknown');
    }

    private static function resolveUserId(Request $request): ?int
    {
        // If auth middleware already populated user context, prefer it.
        if ($request->user !== null && isset($request->user->sub)) {
            $sub = (int) $request->user->sub;
            if ($sub > 0) {
                return $sub;
            }
        }

        // Otherwise, try best-effort decode from Bearer token (no hard failure).
        $token = $request->bearerToken();
        if ($token === null || $token === '') {
            return null;
        }
        try {
            $payload = JwtService::decodeAccess($token);
            $sub = (int) ($payload->sub ?? 0);
            return $sub > 0 ? $sub : null;
        } catch (\Throwable) {
            return null;
        }
    }

    private static function logBlocked(
        Request $request,
        string $ip,
        string $scope,
        int $limit,
        int $windowSec,
        int $retryAfter,
        int $burst,
        ?int $userId
    ): void {
        $msg = [
            'request_id' => $request->requestId,
            'ip' => $ip,
            'user_id' => $userId,
            'route' => $request->path,
            'status' => 429,
            'reason' => 'rate_limit_exceeded',
            'timestamp' => date('c'),
            'scope' => $scope,
            'limit' => $limit,
            'window_sec' => $windowSec,
            'burst' => $burst,
            'algorithm' => 'token_bucket_sliding',
            'backend' => self::backend(),
            'retry_after' => $retryAfter,
        ];
        JsonLineLogger::write('rate-limit.log', $msg);
    }
}
