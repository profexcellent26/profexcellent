<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

/**
 * Publishes to the same Redis channels consumed by realtime/live-chat-ws (pub/sub).
 */
final class LiveChatRedisPublisher
{
    /**
     * Fan-out a chat_message envelope to WebSocket subscribers on stream_key.
     *
     * @param array<string, mixed> $wsMessageBody Same shape as Node live-chat-ws chat_message.message
     */
    public static function publishChatMessage(string $streamKey, array $wsMessageBody): void
    {
        $redis = RedisClient::connection();
        if ($redis === null) {
            return;
        }
        $channel = 'live:chat:' . $streamKey;
        $payload = json_encode([
            'event' => 'chat_message',
            'stream_key' => $streamKey,
            'message' => $wsMessageBody,
            'source' => 'php-api',
        ], JSON_UNESCAPED_UNICODE);
        if ($payload !== false) {
            $redis->publish($channel, $payload);
        }
    }
}
