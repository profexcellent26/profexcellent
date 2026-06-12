# Live Chat WebSocket Service

Production-ready realtime chat for live streams using:

- `ws` WebSocket server
- Redis pub/sub for horizontal fanout
- PHP API auth (`/api/live/verify-stream?mode=ws`)

## Start

```bash
npm install
npm run start
```

## WebSocket connect

```text
ws://yourdomain.com:3001?token=<access_jwt>&stream_key=<stream_key>
```

## Message types

- Client -> server:
  - `{"type":"message","message":"hello"}`
  - `{"type":"mute_user","user_id":123}` (admin only)
  - `{"type":"unmute_user","user_id":123}` (admin only)
  - `{"type":"delete_message","message_id":"..."}`

- Server -> client:
  - `connected`
  - `history`
  - `chat_message`
  - `user_muted` / `user_unmuted`
  - `delete_message`
  - `error`

## NGINX websocket proxy

```nginx
location /ws/live-chat/ {
  proxy_http_version 1.1;
  proxy_set_header Upgrade $http_upgrade;
  proxy_set_header Connection "upgrade";
  proxy_set_header Host $host;
  proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
  proxy_pass http://127.0.0.1:3001/;
}
```
