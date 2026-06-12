<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class RedisClient
{
    /** @var \Redis|null */
    private static ?\Redis $redis = null;

    public static function connection(): ?\Redis
    {
        if (self::$redis instanceof \Redis) {
            return self::$redis;
        }
        if (!class_exists(\Redis::class)) {
            return null;
        }

        $host = trim((string) ($_ENV['REDIS_HOST'] ?? $_ENV['RATE_LIMIT_REDIS_HOST'] ?? ''));
        if ($host === '') {
            return null;
        }
        $port = (int) ($_ENV['REDIS_PORT'] ?? $_ENV['RATE_LIMIT_REDIS_PORT'] ?? 6379);
        $db = (int) ($_ENV['REDIS_DB'] ?? $_ENV['RATE_LIMIT_REDIS_DB'] ?? 0);
        $password = (string) ($_ENV['REDIS_PASSWORD'] ?? $_ENV['RATE_LIMIT_REDIS_PASSWORD'] ?? '');
        $timeout = (float) ($_ENV['REDIS_TIMEOUT'] ?? $_ENV['RATE_LIMIT_REDIS_TIMEOUT'] ?? 0.5);

        try {
            $redis = new \Redis();
            if (!$redis->connect($host, $port, $timeout)) {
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
}
