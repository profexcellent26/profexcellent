<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\RedisClient;
use ProfExcellent\Core\RedisQueue;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\Storage\StorageServiceFactory;

final class LiveRecordingController
{
    private const STATUS_RECORDING = 'recording';
    private const STATUS_PROCESSING = 'processing';
    private const STATUS_READY = 'ready';

    private function role(Request $request): string
    {
        return strtolower((string) ($request->user->role ?? ''));
    }

    private function userId(Request $request): int
    {
        return (int) ($request->user->sub ?? 0);
    }

    private function schoolId(Request $request): int
    {
        $sid = (int) ($request->effectiveSchoolId ?? 0);
        if ($sid < 1) {
            Response::error('École manquante', 403);
        }
        return $sid;
    }

    private function normalizeStreamKey(string $raw): string
    {
        $k = strtolower(trim($raw));
        $k = preg_replace('/[^a-z0-9_-]/', '_', $k) ?? '';
        $k = trim($k, '_-');
        return $k === '' ? '' : substr($k, 0, 96);
    }

    private function recordingsRoot(): string
    {
        return rtrim((string) ($_ENV['LIVE_RECORDINGS_ROOT'] ?? '/var/www/recordings'), '/');
    }

    private function hlsLiveRoot(): string
    {
        return rtrim((string) ($_ENV['LIVE_HLS_ROOT'] ?? '/var/www/hls'), '/');
    }

    private function authInternalSecret(Request $request): void
    {
        $expected = trim((string) ($_ENV['LIVE_AUTH_INTERNAL_SECRET'] ?? ''));
        if ($expected === '') {
            return;
        }
        $provided = trim((string) ($request->header('X-Auth-Internal-Secret') ?? ''));
        if (!hash_equals($expected, $provided)) {
            Response::error('Forbidden', 403);
        }
    }

    private function signingSecret(): string
    {
        $secret = trim((string) ($_ENV['LIVE_SIGNING_SECRET'] ?? ''));
        if ($secret === '') {
            Response::error('LIVE_SIGNING_SECRET non configuré', 503);
        }
        return $secret;
    }

    private function b64UrlEncode(string $raw): string
    {
        return rtrim(strtr(base64_encode($raw), '+/', '-_'), '=');
    }

    private function b64UrlDecode(string $raw): ?string
    {
        $base = strtr($raw, '-_', '+/');
        $pad = strlen($base) % 4;
        if ($pad > 0) {
            $base .= str_repeat('=', 4 - $pad);
        }
        $out = base64_decode($base, true);
        return is_string($out) ? $out : null;
    }

    private function createReplayToken(int $userId, int $recordingId, string $streamKey, int $expires): string
    {
        $payload = $this->b64UrlEncode((string) json_encode([
            'uid' => $userId,
            'recording_id' => $recordingId,
            'stream_key' => $streamKey,
            'scope' => 'replay',
        ], JSON_UNESCAPED_UNICODE));
        $sig = hash_hmac('sha256', $payload . '|' . $expires, $this->signingSecret());
        return $payload . '.' . $sig;
    }

    /**
     * @return array{uid:int,recording_id:int,stream_key:string,scope:string}|null
     */
    private function decodeReplayToken(string $token, int $expires): ?array
    {
        $parts = explode('.', $token, 2);
        if (count($parts) !== 2) {
            return null;
        }
        [$payload64, $sig] = $parts;
        $expected = hash_hmac('sha256', $payload64 . '|' . $expires, $this->signingSecret());
        if (!hash_equals($expected, $sig)) {
            return null;
        }
        $decoded = $this->b64UrlDecode($payload64);
        if ($decoded === null) {
            return null;
        }
        $json = json_decode($decoded, true);
        if (!is_array($json)) {
            return null;
        }
        return [
            'uid' => (int) ($json['uid'] ?? 0),
            'recording_id' => (int) ($json['recording_id'] ?? 0),
            'stream_key' => $this->normalizeStreamKey((string) ($json['stream_key'] ?? '')),
            'scope' => (string) ($json['scope'] ?? ''),
        ];
    }

    /**
     * @return array{id:int,teacher_id:int,status:string}
     */
    private function getCourseForStream(\PDO $pdo, int $schoolId, string $streamKey): array
    {
        $st = $pdo->prepare(
            'SELECT id, teacher_id, status
             FROM live_courses
             WHERE school_id = ? AND stream_key = ?
             LIMIT 1'
        );
        $st->execute([$schoolId, $streamKey]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Stream introuvable', 404);
        }
        return [
            'id' => (int) $row['id'],
            'teacher_id' => (int) $row['teacher_id'],
            'status' => (string) $row['status'],
        ];
    }

    private function userCanAccessCourse(\PDO $pdo, int $courseId, int $teacherId, int $userId): bool
    {
        if ($userId < 1) {
            return false;
        }
        if ($userId === $teacherId) {
            return true;
        }
        $roleSt = $pdo->prepare('SELECT role FROM users WHERE id = ? LIMIT 1');
        $roleSt->execute([$userId]);
        $role = strtolower((string) ($roleSt->fetchColumn() ?: ''));
        if ($role === 'admin') {
            return true;
        }
        $enr = $pdo->prepare(
            'SELECT id FROM live_course_enrollments WHERE live_course_id = ? AND user_id = ? LIMIT 1'
        );
        $enr->execute([$courseId, $userId]);
        return (bool) $enr->fetch();
    }

    private function log(Request $request, string $event, array $extra = []): void
    {
        JsonLineLogger::write('live-recordings.log', array_merge([
            'event' => $event,
            'request_id' => $request->requestId,
            'ip' => (string) ($request->server['REMOTE_ADDR'] ?? 'unknown'),
            'route' => $request->path,
            'timestamp' => date('c'),
        ], $extra));
    }

    /**
     * @return array<string, mixed>|null
     */
    private function replayMetaCacheGet(int $id): ?array
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return null;
        }
        try {
            $raw = $redis->get('live:replay:' . $id . ':meta');
            if (!is_string($raw) || trim($raw) === '') {
                return null;
            }
            $data = json_decode($raw, true);
            return is_array($data) ? $data : null;
        } catch (\Throwable) {
            return null;
        }
    }

    private function replayMetaCacheSet(int $id, array $meta): void
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return;
        }
        try {
            $redis->set('live:replay:' . $id . ':meta', (string) json_encode($meta, JSON_UNESCAPED_UNICODE), 120);
        } catch (\Throwable) {
        }
    }

    /**
     * @return array<string, mixed>|null
     */
    private function replayListCacheGet(string $streamKey, int $page): ?array
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return null;
        }
        try {
            $raw = $redis->get('live:replays:' . $streamKey . ':' . $page);
            if (!is_string($raw) || trim($raw) === '') {
                return null;
            }
            $data = json_decode($raw, true);
            return is_array($data) ? $data : null;
        } catch (\Throwable) {
            return null;
        }
    }

    private function replayListCacheSet(string $streamKey, int $page, array $payload): void
    {
        $redis = RedisClient::connection();
        if (!$redis) {
            return;
        }
        try {
            $redis->set('live:replays:' . $streamKey . ':' . $page, (string) json_encode($payload, JSON_UNESCAPED_UNICODE), 60);
        } catch (\Throwable) {
        }
    }

    public function startRecording(Request $request): void
    {
        $uid = $this->userId($request);
        if ($uid < 1) {
            Response::error('Unauthorized', 401);
        }
        $role = $this->role($request);
        if (!in_array($role, ['admin', 'prof'], true)) {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $body = $request->json();
        $errors = Validator::validate($body, ['stream_key' => 'required|min:2']);
        Validator::failIfAny($errors);
        $streamKey = $this->normalizeStreamKey((string) $body['stream_key']);
        if ($streamKey === '') {
            Response::error('stream_key invalide', 422);
        }
        $title = trim((string) ($body['title'] ?? 'Live replay'));
        $pdo = Database::pdo();
        $course = $this->getCourseForStream($pdo, $schoolId, $streamKey);
        if ($role === 'prof' && $course['teacher_id'] !== $uid) {
            Response::error('Accès refusé', 403);
        }

        $startedAt = date('Y-m-d H:i:s');
        $stamp = date('Ymd_His');
        $relative = '/recordings/' . $streamKey . '/' . $stamp . '/index.m3u8';
        $st = $pdo->prepare(
            'INSERT INTO live_recordings
            (stream_key, title, started_at, file_path, created_by, status)
            VALUES (?, ?, ?, ?, ?, ?)'
        );
        $st->execute([$streamKey, $title, $startedAt, $relative, $uid, self::STATUS_RECORDING]);
        $id = (int) $pdo->lastInsertId();

        $redis = RedisClient::connection();
        if ($redis) {
            $redis->set('live:stream:' . $streamKey . ':status', 'LIVE', 120);
        }

        $this->log($request, 'recording_started', [
            'recording_id' => $id,
            'stream_key' => $streamKey,
            'created_by' => $uid,
        ]);
        Response::success([
            'id' => $id,
            'stream_key' => $streamKey,
            'status' => self::STATUS_RECORDING,
            'started_at' => $startedAt,
            'file_path' => $relative,
        ], 201);
    }

    public function stopRecording(Request $request): void
    {
        $uid = $this->userId($request);
        if ($uid < 1) {
            Response::error('Unauthorized', 401);
        }
        $role = $this->role($request);
        if (!in_array($role, ['admin', 'prof'], true)) {
            Response::error('Accès refusé', 403);
        }
        $body = $request->json();
        $errors = Validator::validate($body, ['recording_id' => 'required|int']);
        Validator::failIfAny($errors);
        $id = (int) $body['recording_id'];
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_recordings WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Recording introuvable', 404);
        }

        $schoolId = $this->schoolId($request);
        $course = $this->getCourseForStream($pdo, $schoolId, (string) $row['stream_key']);
        if ($role === 'prof' && $course['teacher_id'] !== $uid) {
            Response::error('Accès refusé', 403);
        }
        $endedAt = date('Y-m-d H:i:s');
        $duration = max(
            0,
            strtotime($endedAt) - strtotime((string) $row['started_at'])
        );
        $pdo->prepare(
            'UPDATE live_recordings
             SET ended_at = ?, duration = ?, status = ?
             WHERE id = ?'
        )->execute([$endedAt, $duration, self::STATUS_PROCESSING, $id]);

        RedisQueue::push('queue:live:jobs', [
            'type' => 'finalize_recording',
            'recording_id' => $id,
            'stream_key' => (string) $row['stream_key'],
            'requested_at' => time(),
        ]);
        RedisQueue::push('queue:live:jobs', [
            'type' => 'analytics_aggregation',
            'stream_key' => (string) $row['stream_key'],
            'requested_at' => time(),
        ]);

        $this->log($request, 'recording_stopped', [
            'recording_id' => $id,
            'stream_key' => (string) $row['stream_key'],
            'ended_at' => $endedAt,
            'duration' => $duration,
        ]);
        Response::success([
            'id' => $id,
            'status' => self::STATUS_PROCESSING,
            'ended_at' => $endedAt,
            'duration' => $duration,
        ]);
    }

    public function replay(Request $request): void
    {
        $uid = $this->userId($request);
        if ($uid < 1) {
            Response::error('Unauthorized', 401);
        }
        $id = (int) ($request->routeParams['id'] ?? 0);
        $rec = $this->replayMetaCacheGet($id);
        if ($rec === null) {
            $pdo = Database::pdo();
            $st = $pdo->prepare('SELECT * FROM live_recordings WHERE id = ? LIMIT 1');
            $st->execute([$id]);
            $rec = $st->fetch();
        } else {
            $pdo = Database::pdo();
        }
        if (!$rec) {
            Response::error('Replay introuvable', 404);
        }
        if ((string) $rec['status'] !== self::STATUS_READY) {
            Response::error('Replay en cours de traitement', 409);
        }

        $courseSt = $pdo->prepare(
            'SELECT id, teacher_id FROM live_courses WHERE stream_key = ? LIMIT 1'
        );
        $courseSt->execute([(string) $rec['stream_key']]);
        $course = $courseSt->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        $ok = $this->userCanAccessCourse(
            $pdo,
            (int) $course['id'],
            (int) $course['teacher_id'],
            $uid
        );
        if (!$ok) {
            Response::error('Accès refusé', 403);
        }

        $ttl = max(60, (int) ($_ENV['LIVE_SIGN_TTL'] ?? 3600));
        $expires = time() + $ttl;
        $playback = (string) $rec['file_path'];
        $storageType = strtolower((string) ($rec['storage_type'] ?? 'local'));
        $storage = StorageServiceFactory::makeFromEnv();
        if ($storageType === 's3') {
            $signed = $storage->signedReplayUrl($playback, $ttl);
        } else {
            $token = $this->createReplayToken(
                $uid,
                $id,
                (string) $rec['stream_key'],
                $expires
            );
            $signed = $playback . '?' . http_build_query([
                'token' => $token,
                'expires' => $expires,
            ]);
        }

        $this->replayMetaCacheSet($id, $rec);

        Response::success([
            'id' => $id,
            'stream_key' => (string) $rec['stream_key'],
            'status' => (string) $rec['status'],
            'storage_type' => $storageType,
            'signed_playback_url' => $signed,
            'expires' => $expires,
            'expires_at' => date('c', $expires),
        ]);
    }

    public function listReplays(Request $request): void
    {
        $uid = $this->userId($request);
        if ($uid < 1) {
            Response::error('Unauthorized', 401);
        }
        $streamKey = $this->normalizeStreamKey((string) ($request->query['stream_key'] ?? ''));
        if ($streamKey === '') {
            Response::error('stream_key requis', 422);
        }
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $limit = max(1, min(100, (int) ($request->query['limit'] ?? 10)));

        $cached = $this->replayListCacheGet($streamKey, $page);
        if ($cached !== null) {
            Response::success($cached);
        }

        $pdo = Database::pdo();
        $courseSt = $pdo->prepare('SELECT id, teacher_id FROM live_courses WHERE stream_key = ? LIMIT 1');
        $courseSt->execute([$streamKey]);
        $course = $courseSt->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        $ok = $this->userCanAccessCourse(
            $pdo,
            (int) $course['id'],
            (int) $course['teacher_id'],
            $uid
        );
        if (!$ok) {
            Response::error('Accès refusé', 403);
        }

        $offset = ($page - 1) * $limit;
        $countSt = $pdo->prepare(
            'SELECT COUNT(*) FROM live_recordings WHERE stream_key = ? AND status = ?'
        );
        $countSt->execute([$streamKey, self::STATUS_READY]);
        $total = (int) ($countSt->fetchColumn() ?: 0);

        $st = $pdo->prepare(
            'SELECT lr.id, lr.title, lr.duration, lr.started_at, lc.thumbnail_url
             FROM live_recordings lr
             LEFT JOIN live_courses lc ON lc.stream_key = lr.stream_key
             WHERE lr.stream_key = ? AND lr.status = ?
             ORDER BY lr.started_at DESC
             LIMIT ' . $limit . ' OFFSET ' . $offset
        );
        $st->execute([$streamKey, self::STATUS_READY]);

        $items = [];
        foreach ($st->fetchAll() as $row) {
            $items[] = [
                'id' => (int) ($row['id'] ?? 0),
                'title' => (string) ($row['title'] ?? ''),
                'duration' => (int) ($row['duration'] ?? 0),
                'started_at' => (string) ($row['started_at'] ?? ''),
                'thumbnail' => isset($row['thumbnail_url']) && $row['thumbnail_url'] !== null
                    ? (string) $row['thumbnail_url']
                    : null,
            ];
        }

        $payload = [
            'stream_key' => $streamKey,
            'page' => $page,
            'limit' => $limit,
            'total' => $total,
            'last_page' => max(1, (int) ceil($total / $limit)),
            'items' => $items,
        ];
        $this->replayListCacheSet($streamKey, $page, $payload);
        Response::success($payload);
    }

    public function verifyRecording(Request $request): void
    {
        $this->authInternalSecret($request);
        $token = trim((string) ($request->query['token'] ?? ''));
        $expires = (int) ($request->query['expires'] ?? 0);
        if ($token === '' || $expires <= 0 || $expires < time()) {
            Response::error('Forbidden', 403);
        }
        $payload = $this->decodeReplayToken($token, $expires);
        if (!$payload || $payload['scope'] !== 'replay') {
            Response::error('Forbidden', 403);
        }

        $originalUri = trim((string) ($request->header('X-Original-URI') ?? ''));
        $requestedPath = (string) (parse_url($originalUri, PHP_URL_PATH) ?? '');

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_recordings WHERE id = ? LIMIT 1');
        $st->execute([$payload['recording_id']]);
        $rec = $st->fetch();
        if (!$rec) {
            Response::error('Forbidden', 403);
        }
        if ((string) $rec['status'] !== self::STATUS_READY) {
            Response::error('Forbidden', 403);
        }
        if (strtolower((string) ($rec['storage_type'] ?? 'local')) === 's3') {
            Response::error('Forbidden', 403);
        }
        if ($this->normalizeStreamKey((string) $rec['stream_key']) !== $payload['stream_key']) {
            Response::error('Forbidden', 403);
        }
        if ($requestedPath !== '' && $requestedPath !== (string) $rec['file_path']) {
            $baseDir = dirname((string) $rec['file_path']);
            if (!str_starts_with($requestedPath, $baseDir . '/')) {
                Response::error('Forbidden', 403);
            }
        }

        $courseSt = $pdo->prepare('SELECT id, teacher_id FROM live_courses WHERE stream_key = ? LIMIT 1');
        $courseSt->execute([(string) $rec['stream_key']]);
        $course = $courseSt->fetch();
        if (!$course) {
            Response::error('Forbidden', 403);
        }
        $ok = $this->userCanAccessCourse(
            $pdo,
            (int) $course['id'],
            (int) $course['teacher_id'],
            (int) $payload['uid']
        );
        if (!$ok) {
            Response::error('Forbidden', 403);
        }
        Response::success(['ok' => true]);
    }
}
