/* eslint-disable no-console */
const crypto = require('node:crypto');
const { URL } = require('node:url');
const Redis = require('ioredis');
const WebSocket = require('ws');

const INSTANCE_ID = crypto.randomUUID();
const WS_HOST = process.env.WS_HOST || '0.0.0.0';
const WS_PORT = Number(process.env.WS_PORT || 3001);
const API_BASE_URL = (process.env.API_BASE_URL || 'http://127.0.0.1:8080').replace(/\/+$/, '');
const VERIFY_STREAM_ENDPOINT = process.env.VERIFY_STREAM_ENDPOINT || '/api/live/verify-stream';
const LIVE_AUTH_INTERNAL_SECRET = process.env.LIVE_AUTH_INTERNAL_SECRET || '';
const CHAT_MAX_MESSAGE_LEN = Number(process.env.CHAT_MAX_MESSAGE_LEN || 500);
const CHAT_RATE_LIMIT_COUNT = Number(process.env.CHAT_RATE_LIMIT_COUNT || 5);
const CHAT_RATE_LIMIT_WINDOW_SEC = Number(process.env.CHAT_RATE_LIMIT_WINDOW_SEC || 10);
const CHAT_SPAM_BLOCK_SEC = Number(process.env.CHAT_SPAM_BLOCK_SEC || 30);
const CHAT_HISTORY_SIZE = Number(process.env.CHAT_HISTORY_SIZE || 50);
const CHAT_PRESENCE_TTL_SEC = Number(process.env.CHAT_PRESENCE_TTL_SEC || 120);

const redisOptions = {
  host: process.env.REDIS_HOST || '127.0.0.1',
  port: Number(process.env.REDIS_PORT || 6379),
  db: Number(process.env.REDIS_DB || 0),
  maxRetriesPerRequest: null,
  enableReadyCheck: true
};
if (process.env.REDIS_PASSWORD) {
  redisOptions.password = process.env.REDIS_PASSWORD;
}

const redisCmd = new Redis(redisOptions);
const redisPub = new Redis(redisOptions);
const redisSub = new Redis(redisOptions);

const wss = new WebSocket.Server({ host: WS_HOST, port: WS_PORT });
const streamSockets = new Map(); // streamKey -> Set<ws>
const wsMeta = new WeakMap(); // ws -> { userId, username, avatar, role, streamKey, token, authCheckedAtMs }
const subscribedStreams = new Set();

function viewersKey(streamKey) {
  return `live:chat:${streamKey}:viewers`;
}
function historyKey(streamKey) {
  return `live:chat:${streamKey}:history`;
}
function mutedKey(streamKey) {
  return `live:chat:${streamKey}:muted`;
}
function spamWindowKey(streamKey, userId) {
  return `live:chat:spam:${streamKey}:${userId}:window`;
}
function spamBlockedKey(streamKey, userId) {
  return `live:chat:spam:${streamKey}:${userId}:blocked`;
}
function pubsubChannel(streamKey) {
  return `live:chat:${streamKey}`;
}

function tryParseJson(text) {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function sanitizeMessage(input) {
  if (typeof input !== 'string') return '';
  let msg = input.replace(/[\u0000-\u001f\u007f]/g, '').trim();
  if (msg.length > CHAT_MAX_MESSAGE_LEN) {
    msg = msg.slice(0, CHAT_MAX_MESSAGE_LEN);
  }
  return msg;
}

function send(ws, payload) {
  if (ws.readyState !== WebSocket.OPEN) return;
  ws.send(JSON.stringify(payload));
}

function broadcastLocal(streamKey, payload, exceptUserId = null) {
  const set = streamSockets.get(streamKey);
  if (!set || set.size === 0) return;
  const data = JSON.stringify(payload);
  for (const ws of set) {
    if (ws.readyState !== WebSocket.OPEN) continue;
    if (exceptUserId != null) {
      const m = wsMeta.get(ws);
      if (m && Number(m.userId) === Number(exceptUserId)) continue;
    }
    ws.send(data);
  }
}

function broadcastToTeachers(streamKey, payload) {
  const set = streamSockets.get(streamKey);
  if (!set || set.size === 0) return;
  const data = JSON.stringify(payload);
  for (const ws of set) {
    if (ws.readyState !== WebSocket.OPEN) continue;
    const m = wsMeta.get(ws);
    const r = String(m?.role || '').toLowerCase();
    if (
      r === 'teacher' ||
      r === 'prof' ||
      r === 'admin' ||
      r === 'school_admin'
    ) {
      ws.send(data);
    }
  }
}

async function verifyConnectionAuth(token, streamKey) {
  const query = new URLSearchParams({
    mode: 'ws',
    token,
    stream_key: streamKey
  });
  const url = `${API_BASE_URL}${VERIFY_STREAM_ENDPOINT}?${query.toString()}`;
  const headers = {};
  if (LIVE_AUTH_INTERNAL_SECRET) {
    headers['X-Auth-Internal-Secret'] = LIVE_AUTH_INTERNAL_SECRET;
  }
  const res = await fetch(url, { method: 'GET', headers });
  const data = await res.json().catch(() => ({}));
  if (!res.ok || data?.success !== true || !data?.data?.user) {
    return null;
  }
  const user = data.data.user;
  return {
    userId: Number(user.user_id || 0),
    username: String(user.username || ''),
    avatar: String(user.avatar || ''),
    role: String(user.role || 'student'),
    streamKey: String(data.data.stream_key || streamKey)
  };
}

async function ensureSubscription(streamKey) {
  if (subscribedStreams.has(streamKey)) return;
  await redisSub.subscribe(pubsubChannel(streamKey));
  subscribedStreams.add(streamKey);
}

async function publish(streamKey, envelope) {
  await redisPub.publish(pubsubChannel(streamKey), JSON.stringify(envelope));
}

async function pushHistory(streamKey, message) {
  const key = historyKey(streamKey);
  const serialized = JSON.stringify(message);
  await redisCmd.multi()
    .lpush(key, serialized)
    .ltrim(key, 0, CHAT_HISTORY_SIZE - 1)
    .expire(key, CHAT_PRESENCE_TTL_SEC * 10)
    .exec();
}

async function sendHistory(ws, streamKey) {
  const rows = await redisCmd.lrange(historyKey(streamKey), 0, CHAT_HISTORY_SIZE - 1);
  if (!rows || rows.length === 0) return;
  const parsed = rows.map((r) => tryParseJson(r)).filter(Boolean).reverse();
  send(ws, { type: 'history', messages: parsed });
}

async function markPresenceJoin(streamKey, userId) {
  await redisCmd.multi()
    .sadd(viewersKey(streamKey), String(userId))
    .expire(viewersKey(streamKey), CHAT_PRESENCE_TTL_SEC)
    .exec();
}

async function markPresenceLeave(streamKey, userId) {
  await redisCmd.srem(viewersKey(streamKey), String(userId));
}

async function isMuted(streamKey, userId) {
  const v = await redisCmd.hget(mutedKey(streamKey), String(userId));
  return v !== null;
}

async function setMuted(streamKey, userId, reason = 'muted_by_admin') {
  await redisCmd.hset(mutedKey(streamKey), String(userId), reason);
  await redisCmd.expire(mutedKey(streamKey), CHAT_PRESENCE_TTL_SEC * 20);
}

async function unsetMuted(streamKey, userId) {
  await redisCmd.hdel(mutedKey(streamKey), String(userId));
}

async function enforceSpamLimit(streamKey, userId) {
  const blocked = await redisCmd.get(spamBlockedKey(streamKey, userId));
  if (blocked) {
    return { ok: false, reason: 'spam_blocked' };
  }
  const key = spamWindowKey(streamKey, userId);
  const count = await redisCmd.incr(key);
  if (count === 1) {
    await redisCmd.expire(key, CHAT_RATE_LIMIT_WINDOW_SEC);
  }
  if (count > CHAT_RATE_LIMIT_COUNT) {
    await redisCmd.set(spamBlockedKey(streamKey, userId), '1', 'EX', CHAT_SPAM_BLOCK_SEC);
    return { ok: false, reason: 'spam_blocked' };
  }
  return { ok: true };
}

function socketMeta(ws) {
  return wsMeta.get(ws) || null;
}

async function revalidateSocketMeta(meta) {
  const now = Date.now();
  if (now - (meta.authCheckedAtMs || 0) < 15000) {
    return meta;
  }
  const verified = await verifyConnectionAuth(meta.token, meta.streamKey);
  if (!verified) return null;
  return { ...meta, ...verified, authCheckedAtMs: now };
}

async function handleIncoming(ws, rawText) {
  const meta = socketMeta(ws);
  if (!meta) {
    send(ws, { type: 'error', reason: 'not_authenticated' });
    return;
  }

  const fresh = await revalidateSocketMeta(meta);
  if (!fresh) {
    send(ws, { type: 'error', reason: 'auth_failed' });
    ws.close(4001, 'auth_failed');
    return;
  }
  wsMeta.set(ws, fresh);
  const payload = tryParseJson(rawText);
  if (!payload || typeof payload !== 'object') {
    send(ws, { type: 'error', reason: 'invalid_json' });
    return;
  }
  const streamKey = fresh.streamKey;

  if (payload.type === 'message') {
    if (await isMuted(streamKey, fresh.userId)) {
      send(ws, { type: 'error', reason: 'muted' });
      return;
    }
    const spam = await enforceSpamLimit(streamKey, fresh.userId);
    if (!spam.ok) {
      send(ws, { type: 'error', reason: spam.reason });
      return;
    }
    const text = sanitizeMessage(payload.message);
    if (!text) {
      send(ws, { type: 'error', reason: 'empty_message' });
      return;
    }

    const blockedWordsRaw = process.env.CHAT_BLOCK_WORDS || '';
    const blockedWords = blockedWordsRaw
      .split(',')
      .map((w) => w.trim().toLowerCase())
      .filter(Boolean);
    const lower = text.toLowerCase();
    for (const w of blockedWords) {
      if (lower.includes(w)) {
        send(ws, { type: 'error', reason: 'blocked_word' });
        return;
      }
    }

    const chatMessage = {
      id: crypto.randomUUID(),
      user_id: fresh.userId,
      username: fresh.username,
      avatar: fresh.avatar,
      message: text,
      timestamp: Math.floor(Date.now() / 1000),
      role: fresh.role
    };
    await pushHistory(streamKey, chatMessage);
    await publish(streamKey, {
      event: 'chat_message',
      stream_key: streamKey,
      message: chatMessage,
      source: INSTANCE_ID
    });
    return;
  }

  // Moderation: admin only
  const isAdmin = fresh.role === 'admin';
  if (payload.type === 'mute_user') {
    if (!isAdmin) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const target = Number(payload.user_id || 0);
    if (target < 1) {
      send(ws, { type: 'error', reason: 'invalid_user' });
      return;
    }
    await setMuted(streamKey, target, 'muted_by_admin');
    await publish(streamKey, {
      event: 'user_muted',
      stream_key: streamKey,
      user_id: target,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'unmute_user') {
    if (!isAdmin) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const target = Number(payload.user_id || 0);
    if (target < 1) {
      send(ws, { type: 'error', reason: 'invalid_user' });
      return;
    }
    await unsetMuted(streamKey, target);
    await publish(streamKey, {
      event: 'user_unmuted',
      stream_key: streamKey,
      user_id: target,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'delete_message') {
    if (!isAdmin) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const messageId = String(payload.message_id || '').trim();
    if (!messageId) {
      send(ws, { type: 'error', reason: 'invalid_message_id' });
      return;
    }
    await publish(streamKey, {
      event: 'delete_message',
      stream_key: streamKey,
      message_id: messageId,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  // Whiteboard collaboration: only the teacher (role 'teacher'/'prof'/'admin')
  // may publish strokes. Clients receive them as `{ type: 'whiteboard_stroke', stroke }`.
  if (payload.type === 'whiteboard_stroke') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const stroke = sanitizeStroke(payload.stroke);
    if (!stroke) {
      send(ws, { type: 'error', reason: 'invalid_stroke' });
      return;
    }
    await publish(streamKey, {
      event: 'whiteboard_stroke',
      stream_key: streamKey,
      stroke,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'whiteboard_clear') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    await publish(streamKey, {
      event: 'whiteboard_clear',
      stream_key: streamKey,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'document_page') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const pageIndex = Math.max(0, Math.floor(Number(payload.page_index ?? 0)));
    const imageUrl = sanitizeHttpUrl(payload.image_url);
    if (!imageUrl) {
      send(ws, { type: 'error', reason: 'invalid_document' });
      return;
    }
    await publish(streamKey, {
      event: 'document_page',
      stream_key: streamKey,
      page_index: pageIndex,
      image_url: imageUrl,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'document_navigate') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const pageIndex = Math.max(0, Math.floor(Number(payload.page_index ?? 0)));
    await publish(streamKey, {
      event: 'document_navigate',
      stream_key: streamKey,
      page_index: pageIndex,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'video_mode') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    await publish(streamKey, {
      event: 'video_mode',
      stream_key: streamKey,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'session_ended') {
    if (!canPublishWhiteboard(fresh.role)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    await publish(streamKey, {
      event: 'session_ended',
      stream_key: streamKey,
      by_user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  if (payload.type === 'raise_hand') {
    const r = String(fresh.role || '').toLowerCase();
    if (!['etudiant', 'student', 'eleve'].includes(r)) {
      send(ws, { type: 'error', reason: 'forbidden' });
      return;
    }
    const name = sanitizeRaiseHandName(payload.student_name, fresh.username);
    await publish(streamKey, {
      event: 'raise_hand',
      stream_key: streamKey,
      student_name: name,
      user_id: fresh.userId,
      timestamp: Math.floor(Date.now() / 1000),
      source: INSTANCE_ID
    });
    return;
  }

  send(ws, { type: 'error', reason: 'unsupported_type' });
}

function canPublishWhiteboard(role) {
  const r = String(role || '').toLowerCase();
  return r === 'teacher' || r === 'prof' || r === 'admin';
}

const WHITEBOARD_STROKE_TYPES = new Set(['freehand', 'line', 'rect', 'oval', 'text']);
const WHITEBOARD_MAX_POINTS = 4000;
const WHITEBOARD_MAX_TEXT = 2000;

function sanitizeStroke(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const type = String(raw.type || '');
  if (!WHITEBOARD_STROKE_TYPES.has(type)) return null;
  if (type === 'freehand' && Array.isArray(raw.points) && raw.points.length > WHITEBOARD_MAX_POINTS) {
    return null;
  }
  if (type === 'text' && typeof raw.text === 'string' && raw.text.length > WHITEBOARD_MAX_TEXT) {
    return null;
  }
  return raw;
}

function sanitizeHttpUrl(raw) {
  const s = typeof raw === 'string' ? raw.trim() : '';
  if (!s.startsWith('https://') && !s.startsWith('http://')) {
    return '';
  }
  return s.length > 2048 ? s.slice(0, 2048) : s;
}

function sanitizeRaiseHandName(rawName, fallbackUsername) {
  let s = typeof rawName === 'string' ? rawName.replace(/[\u0000-\u001f\u007f]/g, '').trim() : '';
  if (s === '') {
    s = String(fallbackUsername || '').trim();
  }
  if (s.length > 120) {
    s = s.slice(0, 120);
  }
  return s || 'Student';
}

redisSub.on('message', (channel, data) => {
  const payload = tryParseJson(data);
  if (!payload || typeof payload !== 'object') return;
  const streamKey = String(payload.stream_key || '');
  if (!streamKey) return;
  switch (payload.event) {
    case 'chat_message':
      broadcastLocal(streamKey, { type: 'chat_message', ...payload.message });
      break;
    case 'user_muted':
      broadcastLocal(streamKey, {
        type: 'user_muted',
        user_id: payload.user_id,
        by_user_id: payload.by_user_id,
        timestamp: payload.timestamp
      });
      break;
    case 'user_unmuted':
      broadcastLocal(streamKey, {
        type: 'user_unmuted',
        user_id: payload.user_id,
        by_user_id: payload.by_user_id,
        timestamp: payload.timestamp
      });
      break;
    case 'delete_message':
      broadcastLocal(streamKey, {
        type: 'delete_message',
        message_id: payload.message_id,
        by_user_id: payload.by_user_id,
        timestamp: payload.timestamp
      });
      break;
    case 'whiteboard_stroke':
      broadcastLocal(
        streamKey,
        {
          type: 'whiteboard_stroke',
          stroke: payload.stroke,
          by_user_id: payload.by_user_id,
          timestamp: payload.timestamp
        },
        payload.by_user_id
      );
      break;
    case 'whiteboard_clear':
      broadcastLocal(streamKey, {
        type: 'whiteboard_clear',
        by_user_id: payload.by_user_id,
        timestamp: payload.timestamp
      });
      break;
    case 'document_page':
      broadcastLocal(
        streamKey,
        {
          type: 'document_page',
          page_index: payload.page_index,
          image_url: payload.image_url,
          timestamp: payload.timestamp
        },
        payload.by_user_id
      );
      break;
    case 'document_navigate':
      broadcastLocal(
        streamKey,
        {
          type: 'document_navigate',
          page_index: payload.page_index,
          timestamp: payload.timestamp
        },
        payload.by_user_id
      );
      break;
    case 'video_mode':
      broadcastLocal(
        streamKey,
        {
          type: 'video_mode',
          timestamp: payload.timestamp
        },
        payload.by_user_id
      );
      break;
    case 'session_ended':
      broadcastLocal(streamKey, {
        type: 'session_ended',
        timestamp: payload.timestamp
      });
      break;
    case 'raise_hand':
      broadcastToTeachers(streamKey, {
        type: 'raise_hand',
        student_name: payload.student_name,
        user_id: payload.user_id,
        timestamp: payload.timestamp
      });
      break;
    default:
      break;
  }
});

wss.on('connection', async (ws, req) => {
  try {
    const url = new URL(req.url || '/', `ws://${req.headers.host || 'localhost'}`);
    const token = String(url.searchParams.get('token') || '').trim();
    const streamKey = String(url.searchParams.get('stream_key') || '').trim();
    if (!token || !streamKey) {
      ws.close(4000, 'missing_token_or_stream');
      return;
    }

    const verified = await verifyConnectionAuth(token, streamKey);
    if (!verified) {
      ws.close(4001, 'unauthorized');
      return;
    }

    const meta = {
      ...verified,
      token,
      authCheckedAtMs: Date.now()
    };
    wsMeta.set(ws, meta);

    if (!streamSockets.has(meta.streamKey)) {
      streamSockets.set(meta.streamKey, new Set());
    }
    streamSockets.get(meta.streamKey).add(ws);
    await ensureSubscription(meta.streamKey);
    await markPresenceJoin(meta.streamKey, meta.userId);
    await sendHistory(ws, meta.streamKey);

    send(ws, {
      type: 'connected',
      stream_key: meta.streamKey,
      user_id: meta.userId,
      username: meta.username,
      role: meta.role
    });

    ws.on('message', (buf) => {
      const text = Buffer.isBuffer(buf) ? buf.toString('utf8') : String(buf || '');
      handleIncoming(ws, text).catch((err) => {
        console.error('chat message error', err);
        send(ws, { type: 'error', reason: 'server_error' });
      });
    });

    ws.on('close', async () => {
      const m = socketMeta(ws);
      if (!m) return;
      const set = streamSockets.get(m.streamKey);
      if (set) {
        set.delete(ws);
        if (set.size === 0) {
          streamSockets.delete(m.streamKey);
        }
      }
      await markPresenceLeave(m.streamKey, m.userId);
    });

    ws.on('error', () => {});
  } catch (err) {
    console.error('connection setup error', err);
    ws.close(1011, 'server_error');
  }
});

setInterval(() => {
  for (const ws of wss.clients) {
    if (ws.readyState === WebSocket.OPEN) {
      ws.ping();
    }
  }
}, 20000);

console.log(`[live-chat-ws] instance=${INSTANCE_ID} listening on ws://${WS_HOST}:${WS_PORT}`);
