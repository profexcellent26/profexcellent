# Live Recording & Replay Architecture

## 1) NGINX (HLS recording-ready)

```nginx
rtmp {
  server {
    listen 1935;
    chunk_size 4096;

    application live {
      live on;
      record off;

      # Keep HLS segments while live (required for post-live finalize)
      hls on;
      hls_path /var/www/hls;
      hls_nested on;
      hls_fragment 2s;
      hls_playlist_length 120s;
      hls_cleanup off;
      hls_fragment_naming system;
      hls_type live;
    }
  }
}

http {
  server {
    listen 80;
    server_name yourdomain.com;

    # LIVE HLS (already protected)
    location /hls/ {
      auth_request /auth;
      proxy_set_header X-Original-URI $request_uri;
      types { application/vnd.apple.mpegurl m3u8; video/mp2t ts; }
      add_header Cache-Control no-cache;
      root /var/www;
    }

    # REPLAY HLS
    location /recordings/ {
      auth_request /auth-recording;
      proxy_set_header X-Original-URI $request_uri;
      types { application/vnd.apple.mpegurl m3u8; video/mp2t ts; }
      add_header Cache-Control no-cache;
      root /var/www;
    }

    location = /auth {
      internal;
      proxy_pass_request_body off;
      proxy_set_header Content-Length "";
      proxy_set_header X-Auth-Internal-Secret "change_me_internal_auth_secret";
      proxy_pass http://127.0.0.1:8080/api/live/verify-stream?token=$arg_token&expires=$arg_expires;
    }

    location = /auth-recording {
      internal;
      proxy_pass_request_body off;
      proxy_set_header Content-Length "";
      proxy_set_header X-Auth-Internal-Secret "change_me_internal_auth_secret";
      proxy_pass http://127.0.0.1:8080/api/live/verify-recording?token=$arg_token&expires=$arg_expires;
    }
  }
}
```

## 2) Folder layout

- Live capture cache: `/var/www/hls/{stream_key}/`
- Final replay path: `/var/www/recordings/{stream_key}/{timestamp}/index.m3u8`

Worker `finalize_recording` moves `.m3u8` and `.ts` from live cache to replay folder and marks recording as ready.

## 3) SQL

Run:

- `docs/sql/24_live_sessions.sql`
- `docs/sql/25_live_recordings.sql`

## 4) API

- `POST /api/live/start-recording`
- `POST /api/live/stop-recording`
- `GET /api/live/replay/{id}`
- `GET /api/live/verify-recording` (NGINX internal auth)

## 5) Redis architecture (10k+ ready)

- Viewers set: `live:stream:{stream_key}:viewers`
- Chat pub/sub: `live:chat:{stream_key}`
- Rate limit keys: `rate_limit:{scope}:{subject}`
- Live status cache: `live:stream:{stream_key}:status`
- Queue: `queue:live:jobs`

## 6) Workers

- Worker process:
  - `php app/api/workers/live_jobs_worker.php`
- Periodic maintenance enqueue (from cron or scheduler):
  - `POST /api/internal/live/maintenance` with `X-Internal-Secret` header

Queue jobs supported:

- `finalize_recording`
- `cleanup_old_segments`
- `analytics_aggregation`
- `move_to_cold_storage`
