<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class RedisQueue
{
    public static function push(string $queueKey, array $job): bool
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return false;
        }
        $payload = json_encode($job, JSON_UNESCAPED_UNICODE);
        if (!is_string($payload)) {
            return false;
        }
        try {
            $redis->rPush($queueKey, $payload);
            return true;
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * @return array<string, mixed>|null
     */
    public static function popBlocking(string $queueKey, int $timeoutSec = 5): ?array
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return null;
        }
        try {
            $res = $redis->blPop([$queueKey], $timeoutSec);
            if (!is_array($res) || count($res) < 2) {
                return null;
            }
            $decoded = json_decode((string) $res[1], true);
            if (!is_array($decoded)) {
                return null;
            }

            return $decoded;
        } catch (\Throwable) {
            return null;
        }
    }
}
