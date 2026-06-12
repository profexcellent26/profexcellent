# Live Chat System (Realtime)

## Components

- PHP API auth gate: `GET /api/live/verify-stream?mode=ws&token=...&stream_key=...`
- Node WebSocket service: `realtime/live-chat-ws/src/server.js`
- Redis pub/sub + history + moderation state
- Flutter client: `LiveChatService` + UI integrated in `LivePlayerScreen`

## WebSocket URL

```text
ws://yourdomain.com:3001?token=<access_jwt>&stream_key=<stream_key>
```

## Redis channels/keys

- Pub/Sub fanout: `live:chat:{stream_key}`
- Last 50 messages: `live:chat:{stream_key}:history` (LIST)
- Current viewers in chat: `live:chat:{stream_key}:viewers` (SET)
- Muted users: `live:chat:{stream_key}:muted` (HASH)
- Spam keys:
  - `live:chat:spam:{stream_key}:{user_id}:window`
  - `live:chat:spam:{stream_key}:{user_id}:blocked`

## Anti-spam

- 5 messages / 10 seconds / user
- temporary block for 30 seconds when exceeded

## Moderation events

- `mute_user` (admin only)
- `unmute_user` (admin only)
- `delete_message` (admin only)

## Horizontal scaling

Each chat server instance:

- publishes messages to Redis channel
- subscribes to stream channels
- broadcasts pub/sub events to local websocket clients

This allows multiple websocket instances behind a load balancer.
