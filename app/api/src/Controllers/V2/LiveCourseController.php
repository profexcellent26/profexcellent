<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\RedisClient;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\JwtService;

final class LiveCourseController
{
    private const LIVE = 'LIVE';
    private const OFFLINE = 'OFFLINE';

    private function schoolId(Request $request): int
    {
        $sid = $request->effectiveSchoolId;
        if ($sid === null || $sid < 1) {
            Response::error('École manquante', 403);
        }

        return $sid;
    }

    private function userId(Request $request): int
    {
        return (int) ($request->user->sub ?? 0);
    }

    private function role(Request $request): string
    {
        return strtolower((string) ($request->user->role ?? ''));
    }

    private function playbackOrigin(): string
    {
        $origin = trim((string) ($_ENV['LIVE_PLAYBACK_ORIGIN'] ?? ''));
        if ($origin !== '') {
            return rtrim($origin, '/');
        }
        $appUrl = trim((string) ($_ENV['APP_URL'] ?? ''));
        if ($appUrl === '') {
            return 'https://yourdomain.com';
        }
        $parts = parse_url($appUrl);
        $scheme = (string) ($parts['scheme'] ?? 'https');
        $host = (string) ($parts['host'] ?? '');
        $port = isset($parts['port']) ? ':' . (int) $parts['port'] : '';
        if ($host === '') {
            return rtrim($appUrl, '/');
        }

        return $scheme . '://' . $host . $port;
    }

    private function rtmpUrl(): string
    {
        $explicit = trim((string) ($_ENV['LIVE_RTMP_URL'] ?? ''));
        if ($explicit !== '') {
            return rtrim($explicit, '/');
        }

        return 'rtmp://yourdomain.com/live';
    }

    private function normalizeStreamKey(string $streamKey): string
    {
        $key = strtolower(trim($streamKey));
        $key = preg_replace('/[^a-z0-9_-]/', '_', $key) ?? '';
        $key = trim($key, '_-');
        if ($key === '') {
            $key = 'course_' . time();
        }

        return substr($key, 0, 96);
    }

    private function makeDefaultStreamKey(int $courseId): string
    {
        return 'course_' . $courseId;
    }

    private function playbackPathFromStreamKey(string $streamKey): string
    {
        return '/hls/' . rawurlencode($streamKey) . '.m3u8';
    }

    private function absolutePlaybackUrl(string $playbackUrl): string
    {
        $url = trim($playbackUrl);
        if ($url === '') {
            return '';
        }
        if (str_starts_with($url, 'http://') || str_starts_with($url, 'https://')) {
            return $url;
        }
        if (!str_starts_with($url, '/')) {
            $url = '/' . $url;
        }

        return $this->playbackOrigin() . $url;
    }

    private function normalizeStatus(string $status): string
    {
        $s = strtolower(trim($status));
        if ($s === 'live') {
            return self::LIVE;
        }

        return self::OFFLINE;
    }

    private function setLiveStatusCache(string $streamKey, string $status): void
    {
        $key = $this->normalizeStreamKey($streamKey);
        if ($key === '') {
            return;
        }
        $redis = RedisClient::connection();
        if (!$redis) {
            return;
        }
        try {
            $redis->set('live:stream:' . $key . ':status', $status, 120);
        } catch (\Throwable) {
            // no-op cache failure
        }
    }

    private function signingSecret(): string
    {
        return trim((string) ($_ENV['LIVE_SIGNING_SECRET'] ?? ''));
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
        $decoded = base64_decode($base, true);
        if (!is_string($decoded)) {
            return null;
        }

        return $decoded;
    }

    private function createStreamToken(int $userId, string $streamKey, int $expires): string
    {
        $payload = $this->b64UrlEncode((string) json_encode([
            'uid' => $userId,
            'stream_key' => $streamKey,
        ], JSON_UNESCAPED_UNICODE));
        $secret = $this->signingSecret();
        $sig = hash_hmac('sha256', $payload . '|' . $expires, $secret);

        return $payload . '.' . $sig;
    }

    /**
     * @return array{uid:int,stream_key:string}|null
     */
    private function decodeAndValidateStreamToken(string $token, int $expires): ?array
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
        $json = $this->b64UrlDecode($payload64);
        if ($json === null) {
            return null;
        }
        $payload = json_decode($json, true);
        if (!is_array($payload)) {
            return null;
        }
        $uid = (int) ($payload['uid'] ?? 0);
        $streamKey = $this->normalizeStreamKey((string) ($payload['stream_key'] ?? ''));
        if ($uid < 1 || $streamKey === '') {
            return null;
        }

        return ['uid' => $uid, 'stream_key' => $streamKey];
    }

    private function assertVerifyAuthRequest(Request $request): void
    {
        $expected = trim((string) ($_ENV['LIVE_AUTH_INTERNAL_SECRET'] ?? ''));
        if ($expected === '') {
            return;
        }
        $provided = trim((string) ($request->header('X-Auth-Internal-Secret') ?? ''));
        if (!hash_equals($expected, $provided)) {
            $this->denyVerify($request, 'invalid_internal_secret');
        }
    }

    private function streamKeyFromHlsPath(string $path): ?string
    {
        if (!str_starts_with($path, '/hls/')) {
            return null;
        }
        $rest = substr($path, 5);
        if ($rest === false || $rest === '') {
            return null;
        }
        $first = explode('/', $rest, 2)[0];
        if ($first === '') {
            return null;
        }
        if (str_ends_with($first, '.m3u8')) {
            $first = substr($first, 0, -5);
        } elseif (str_ends_with($first, '.ts')) {
            $first = substr($first, 0, -3);
        }
        $key = $this->normalizeStreamKey($first);

        return $key !== '' ? $key : null;
    }

    private function userCanAccessLiveCourse(\PDO $pdo, int $courseId, int $teacherId, int $userId): bool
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

    /**
     * @param array<string, mixed> $extra
     */
    private function logVerifyStream(Request $request, string $result, string $reason, array $extra = []): void
    {
        $event = array_merge([
            'request_id' => $request->requestId,
            'ip' => (string) ($request->server['REMOTE_ADDR'] ?? 'unknown'),
            'route' => $request->path,
            'status' => $result === 'allow' ? 200 : 403,
            'reason' => $reason,
            'timestamp' => date('c'),
            'result' => $result,
        ], $extra);
        JsonLineLogger::write('rate-limit.log', $event);
    }

    /**
     * @param array<string, mixed> $extra
     */
    private function denyVerify(Request $request, string $reason, array $extra = []): never
    {
        $this->logVerifyStream($request, 'deny', $reason, $extra);
        Response::error('Forbidden', 403);
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    private function withStreamMeta(array $row): array
    {
        $streamKey = isset($row['stream_key']) ? $this->normalizeStreamKey((string) $row['stream_key']) : '';
        if ($streamKey === '' && isset($row['channel_name']) && (string) $row['channel_name'] !== '') {
            $streamKey = $this->normalizeStreamKey((string) $row['channel_name']);
        }
        if ($streamKey !== '') {
            $row['stream_key'] = $streamKey;
        }
        $playback = isset($row['playback_url']) ? trim((string) $row['playback_url']) : '';
        if ($playback === '' && $streamKey !== '') {
            $playback = $this->playbackPathFromStreamKey($streamKey);
            $row['playback_url'] = $playback;
        }
        $row['status'] = $this->normalizeStatus((string) ($row['status'] ?? ''));
        $row['rtmp_url'] = $this->rtmpUrl();
        if ($playback !== '') {
            $row['playback_absolute_url'] = $this->absolutePlaybackUrl($playback);
        }

        return $row;
    }

    private function assertCronSecret(Request $request): void
    {
        $expected = (string) ($_ENV['LIVE_CRON_SECRET'] ?? '');
        if ($expected === '') {
            Response::error('LIVE_CRON_SECRET non configuré', 503);
        }
        $q = (string) ($request->query['secret'] ?? '');
        $h = (string) ($request->header('X-Live-Cron-Secret') ?? '');
        if (!hash_equals($expected, $q !== '' ? $q : $h)) {
            Response::error('Non autorisé', 403);
        }
    }

    /**
     * @param list<int> $userIds
     * @param array<string, string> $data
     */
    private function sendFcmToUsers(array $userIds, string $title, string $body, array $data = []): int
    {
        $serverKey = $_ENV['FCM_SERVER_KEY'] ?? '';
        if ($serverKey === '' || $userIds === []) {
            return 0;
        }
        try {
            $pdo = Database::pdo();
            $in = implode(',', array_fill(0, count($userIds), '?'));
            $st = $pdo->prepare("SELECT token FROM user_fcm_tokens WHERE user_id IN ({$in})");
            $st->execute($userIds);
            $tokens = array_values(array_filter(array_map(static fn ($r) => (string) ($r['token'] ?? ''), $st->fetchAll())));
            if ($tokens === []) {
                return 0;
            }
            $payload = [
                'registration_ids' => $tokens,
                'notification' => ['title' => $title, 'body' => $body],
                'data' => array_merge(['click_action' => 'FLUTTER_NOTIFICATION_CLICK'], $data),
            ];
            $ch = curl_init('https://fcm.googleapis.com/fcm/send');
            curl_setopt_array($ch, [
                CURLOPT_POST => true,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_HTTPHEADER => [
                    'Authorization: key=' . $serverKey,
                    'Content-Type: application/json',
                ],
                CURLOPT_POSTFIELDS => json_encode($payload, JSON_UNESCAPED_UNICODE),
                CURLOPT_TIMEOUT => 15,
            ]);
            curl_exec($ch);
            curl_close($ch);

            return count($tokens);
        } catch (\Throwable) {
            return 0;
        }
    }

    /**
     * @return list<int>
     */
    private function enrolledUserIds(\PDO $pdo, int $courseId): array
    {
        $st = $pdo->prepare('SELECT user_id FROM live_course_enrollments WHERE live_course_id = ?');
        $st->execute([$courseId]);
        $ids = [];
        foreach ($st->fetchAll() as $r) {
            $ids[] = (int) $r['user_id'];
        }

        return $ids;
    }

    private function sendLiveNotification(int $courseId, string $type, \PDO $pdo): void
    {
        $st = $pdo->prepare(
            'SELECT lc.id, lc.title, lc.stream_key, lc.playback_url, lc.status
             FROM live_courses lc WHERE lc.id = ? LIMIT 1'
        );
        $st->execute([$courseId]);
        $row = $st->fetch();
        if (!$row) {
            return;
        }
        $title = (string) $row['title'];
        $streamKey = (string) ($row['stream_key'] ?? '');
        $playbackUrl = (string) ($row['playback_url'] ?? '');
        $userIds = $this->enrolledUserIds($pdo, $courseId);
        $body = '';
        $nTitle = '';
        $data = [
            'type' => $type,
            'course_id' => (string) $courseId,
            'stream_key' => $streamKey,
            'playback_url' => $playbackUrl,
        ];
        if ($type === 'reminder_10min') {
            $nTitle = 'Cours live dans 10 minutes';
            $body = $title . ' commence bientôt';
        } elseif ($type === 'started') {
            $nTitle = '🔴 Cours live commencé';
            $body = $title . ' est maintenant en direct';
        } elseif ($type === 'finished') {
            $nTitle = 'Cours live terminé';
            $body = $title . ' est terminé';
        } else {
            return;
        }
        $n = $this->sendFcmToUsers($userIds, $nTitle, $body, $data);
        $pdo->prepare(
            'INSERT INTO live_course_notifications (live_course_id, type, recipients_count) VALUES (?, ?, ?)'
        )->execute([$courseId, $type, $n]);
    }

    public function index(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $me = $this->userId($request);
        $pdo = Database::pdo();
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = 20;
        $offset = ($page - 1) * $perPage;
        $statusRaw = trim((string) ($request->query['status'] ?? ''));
        $status = $statusRaw !== '' ? $this->normalizeStatus($statusRaw) : '';
        $teacherId = (int) ($request->query['teacher_id'] ?? 0);
        $niveauId = (int) ($request->query['niveau_id'] ?? 0);
        $where = ['lc.school_id = ?'];
        $params = [$schoolId];
        if ($status !== '') {
            $where[] = 'lc.status = ?';
            $params[] = $status;
        }
        if ($teacherId > 0) {
            $where[] = 'lc.teacher_id = ?';
            $params[] = $teacherId;
        }
        if ($niveauId > 0) {
            $where[] = 'lc.niveau_id = ?';
            $params[] = $niveauId;
        }
        $whereSql = implode(' AND ', $where);
        $countSt = $pdo->prepare("SELECT COUNT(*) FROM live_courses lc WHERE {$whereSql}");
        $countSt->execute($params);
        $total = (int) $countSt->fetchColumn();
        $sql = "SELECT
            lc.*,
            CONCAT(u.nom, ' ', u.prenom) AS teacher_name,
            u.photo AS teacher_avatar,
            n.nom_fr AS niveau_nom,
            m.nom AS matiere_nom,
            (SELECT COUNT(*) FROM live_course_enrollments e WHERE e.live_course_id = lc.id) AS enrolled_count,
            (SELECT COUNT(*) FROM live_course_enrollments e2
                WHERE e2.live_course_id = lc.id AND e2.user_id = ?) AS enrolled_me
            FROM live_courses lc
            INNER JOIN users u ON u.id = lc.teacher_id
            LEFT JOIN niveaux_scolaires n ON n.id = lc.niveau_id
            LEFT JOIN matieres m ON m.id = lc.matiere_id
            WHERE {$whereSql}
            ORDER BY lc.start_date DESC
            LIMIT {$perPage} OFFSET {$offset}";
        $st = $pdo->prepare($sql);
        $st->execute(array_merge([$me], $params));
        $items = array_map(
            fn ($row) => $this->withStreamMeta($row),
            $st->fetchAll()
        );
        $lastPage = max(1, (int) ceil($total / $perPage));
        Response::successList($items, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
            'per_page' => $perPage,
        ]);
    }

    public function show(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $me = $this->userId($request);
        $this->maybeSyncCourseStatus($pdo, $id);
        $st = $pdo->prepare(
            'SELECT lc.*,
                CONCAT(u.nom, \' \', u.prenom) AS teacher_name,
                u.photo AS teacher_avatar,
                n.nom_fr AS niveau_nom,
                m.nom AS matiere_nom,
                (SELECT COUNT(*) FROM live_course_enrollments e WHERE e.live_course_id = lc.id) AS enrolled_count,
                (SELECT COUNT(*) FROM live_course_enrollments e2
                    WHERE e2.live_course_id = lc.id AND e2.user_id = ?) AS enrolled_me
             FROM live_courses lc
             INNER JOIN users u ON u.id = lc.teacher_id
             LEFT JOIN niveaux_scolaires n ON n.id = lc.niveau_id
             LEFT JOIN matieres m ON m.id = lc.matiere_id
             WHERE lc.id = ? AND lc.school_id = ? LIMIT 1'
        );
        $st->execute([$me, $id, $schoolId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Cours live introuvable', 404);
        }
        Response::success(['live_course' => $this->withStreamMeta($row)]);
    }

    /** @param array<string, mixed> $body */
    private function validateStoreBody(array $body, bool $isUpdate): void
    {
        $rules = [
            'title' => 'required|min:2',
            'teacher_id' => 'required|int',
            'niveau_id' => 'required|int',
            'matiere_id' => 'required|int',
            'start_date' => 'required',
            'end_date' => 'required',
        ];
        if (!$isUpdate) {
            $rules['description'] = 'required|min:1';
        }
        $errors = Validator::validate($body, $rules);
        Validator::failIfAny($errors);
    }

    private function boolFromEnv(string $key, bool $default): bool
    {
        $raw = strtolower(trim((string) ($_ENV[$key] ?? '')));
        if ($raw === '') {
            return $default;
        }

        return in_array($raw, ['1', 'true', 'yes', 'on'], true);
    }

    /**
     * @param array<string, mixed> $course
     */
    private function isStreamActive(array $course): bool
    {
        $playback = trim((string) ($course['playback_url'] ?? ''));
        if ($playback === '') {
            $streamKey = trim((string) ($course['stream_key'] ?? ''));
            if ($streamKey === '') {
                $streamKey = trim((string) ($course['channel_name'] ?? ''));
            }
            if ($streamKey === '') {
                return false;
            }
            $playback = $this->playbackPathFromStreamKey($this->normalizeStreamKey($streamKey));
        }
        $url = $this->absolutePlaybackUrl($playback);
        if ($url === '') {
            return false;
        }

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => (int) ($_ENV['LIVE_STREAM_PROBE_TIMEOUT'] ?? 4),
            CURLOPT_CONNECTTIMEOUT => 3,
            CURLOPT_HTTPHEADER => ['Accept: application/vnd.apple.mpegurl'],
            CURLOPT_FOLLOWLOCATION => true,
        ]);
        $body = curl_exec($ch);
        $http = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
        curl_close($ch);
        if ($http < 200 || $http >= 300 || !is_string($body)) {
            return false;
        }
        $b = strtoupper($body);

        return str_contains($b, '#EXTM3U') && str_contains($b, '#EXT-X');
    }

    private function maybeSyncCourseStatus(\PDO $pdo, int $courseId): void
    {
        if (!$this->boolFromEnv('LIVE_STATUS_AUTO_SYNC_ON_READ', true)) {
            return;
        }
        $st = $pdo->prepare('SELECT id, stream_key, playback_url, channel_name, status FROM live_courses WHERE id = ? LIMIT 1');
        $st->execute([$courseId]);
        $course = $st->fetch();
        if (!$course) {
            return;
        }
        $active = $this->isStreamActive($course);
        $next = $active ? self::LIVE : self::OFFLINE;
        $curr = $this->normalizeStatus((string) ($course['status'] ?? ''));
        if ($next === $curr) {
            return;
        }
        $pdo->prepare('UPDATE live_courses SET status = ?, updated_at = NOW() WHERE id = ?')
            ->execute([$next, (int) $course['id']]);
        $this->setLiveStatusCache((string) ($course['stream_key'] ?? $course['channel_name'] ?? ''), $next);
        if ($next === self::LIVE) {
            $this->sendLiveNotification((int) $course['id'], 'started', $pdo);
        } else {
            $this->sendLiveNotification((int) $course['id'], 'finished', $pdo);
        }
    }

    private function saveThumbnailFromUpload(): ?string
    {
        $tmp = $_FILES['thumbnail']['tmp_name'] ?? null;
        if ($tmp === null || !is_uploaded_file($tmp)) {
            return null;
        }
        $maxBytes = 5 * 1024 * 1024;
        $size = (int) ($_FILES['thumbnail']['size'] ?? 0);
        if ($size > $maxBytes) {
            Response::error('Vignette trop volumineuse (max 5 Mo)', 422);
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmp);
        $allowed = ['image/jpeg', 'image/png', 'image/webp'];
        if (!in_array($mime, $allowed, true)) {
            Response::error('Format d’image non autorisé (JPG, PNG, WebP)', 422);
        }
        $extMap = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
        $ext = $extMap[$mime];
        $apiRoot = dirname(__DIR__, 3);
        $storageRoot = $apiRoot . '/storage/uploads/live-courses';
        if (!is_dir($storageRoot) && !mkdir($storageRoot, 0755, true) && !is_dir($storageRoot)) {
            Response::error('Stockage indisponible', 500);
        }
        $storedName = bin2hex(random_bytes(16)) . '.' . $ext;
        $fullPath = $storageRoot . '/' . $storedName;
        if (!move_uploaded_file($tmp, $fullPath)) {
            Response::error('Échec enregistrement vignette', 500);
        }
        $publicBase = rtrim(
            (string) ($_ENV['STORAGE_PUBLIC_URL'] ?? $_ENV['PUBLIC_UPLOAD_URL_BASE'] ?? $_ENV['APP_URL'] ?? ''),
            '/'
        );
        if ($publicBase === '') {
            $publicBase = 'http://localhost';
        }

        return $publicBase . '/uploads/live-courses/' . $storedName;
    }

    public function store(Request $request): void
    {
        if ($this->role($request) !== 'admin') {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $uid = $this->userId($request);
        $ct = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? ''));
        $body = str_contains($ct, 'multipart/form-data') ? $_POST : $request->json();
        $this->validateStoreBody($body, false);
        $pdo = Database::pdo();
        $thumbUrl = $this->saveThumbnailFromUpload();
        if ($thumbUrl === null && isset($body['thumbnail_url'])) {
            $thumbUrl = trim((string) $body['thumbnail_url']);
        }
        $incomingKey = trim((string) ($body['stream_key'] ?? $body['channel_name'] ?? ''));
        $streamKey = $incomingKey !== '' ? $this->normalizeStreamKey($incomingKey) : '';
        $status = $this->normalizeStatus((string) ($body['status'] ?? self::OFFLINE));
        $st = $pdo->prepare(
            'INSERT INTO live_courses
            (school_id, title, title_en, title_ar, description, teacher_id, niveau_id, matiere_id,
             start_date, end_date, stream_key, channel_name, playback_url, thumbnail_url, status, max_participants, created_by)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $playback = trim((string) ($body['playback_url'] ?? ''));
        if ($playback === '' && $streamKey !== '') {
            $playback = $this->playbackPathFromStreamKey($streamKey);
        }
        $st->execute([
            $schoolId,
            (string) $body['title'],
            isset($body['title_en']) ? (string) $body['title_en'] : null,
            isset($body['title_ar']) ? (string) $body['title_ar'] : null,
            (string) $body['description'],
            (int) $body['teacher_id'],
            (int) $body['niveau_id'],
            (int) $body['matiere_id'],
            (string) $body['start_date'],
            (string) $body['end_date'],
            $streamKey !== '' ? $streamKey : null,
            $streamKey !== '' ? $streamKey : null,
            $playback !== '' ? $playback : null,
            $thumbUrl ?: null,
            $status,
            isset($body['max_participants']) ? (int) $body['max_participants'] : 100,
            $uid,
        ]);
        $courseId = (int) $pdo->lastInsertId();
        if ($streamKey === '') {
            $streamKey = $this->makeDefaultStreamKey($courseId);
            $playback = $this->playbackPathFromStreamKey($streamKey);
            $pdo->prepare(
                'UPDATE live_courses
                 SET stream_key = ?, channel_name = ?, playback_url = ?, updated_at = NOW()
                 WHERE id = ? AND school_id = ?'
            )->execute([$streamKey, $streamKey, $playback, $courseId, $schoolId]);
        }
        Response::success([
            'id' => $courseId,
            'stream_key' => $streamKey,
            'playback_url' => $playback,
            'rtmp_url' => $this->rtmpUrl(),
        ], 201);
    }

    public function update(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $role = $this->role($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st->execute([$id, $schoolId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Cours live introuvable', 404);
        }
        $sub = $this->userId($request);
        if ($role === 'prof' && (int) $row['teacher_id'] !== $sub) {
            Response::error('Accès refusé', 403);
        }
        if ($role !== 'admin' && $role !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $body = str_contains(strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? '')), 'multipart/form-data')
            ? $_POST
            : $request->json();
        $this->validateStoreBody($body, true);
        $thumb = $this->saveThumbnailFromUpload();
        $streamKey = $this->normalizeStreamKey((string) ($body['stream_key'] ?? $body['channel_name'] ?? $row['stream_key'] ?? $row['channel_name'] ?? ''));
        if ($streamKey === '') {
            $streamKey = $this->makeDefaultStreamKey($id);
        }
        $playback = trim((string) ($body['playback_url'] ?? $row['playback_url'] ?? ''));
        if ($playback === '') {
            $playback = $this->playbackPathFromStreamKey($streamKey);
        }
        $fields = [
            'title' => (string) ($body['title'] ?? $row['title']),
            'title_en' => isset($body['title_en']) ? (string) $body['title_en'] : $row['title_en'],
            'title_ar' => isset($body['title_ar']) ? (string) $body['title_ar'] : $row['title_ar'],
            'description' => (string) ($body['description'] ?? $row['description']),
            'teacher_id' => (int) ($body['teacher_id'] ?? $row['teacher_id']),
            'niveau_id' => (int) ($body['niveau_id'] ?? $row['niveau_id']),
            'matiere_id' => (int) ($body['matiere_id'] ?? $row['matiere_id']),
            'start_date' => (string) ($body['start_date'] ?? $row['start_date']),
            'end_date' => (string) ($body['end_date'] ?? $row['end_date']),
            'stream_key' => $streamKey,
            'playback_url' => $playback,
            'status' => $this->normalizeStatus((string) ($body['status'] ?? $row['status'])),
            'max_participants' => isset($body['max_participants']) ? (int) $body['max_participants'] : (int) $row['max_participants'],
        ];
        if ($thumb !== null) {
            $fields['thumbnail_url'] = $thumb;
        } elseif (isset($body['thumbnail_url'])) {
            $fields['thumbnail_url'] = (string) $body['thumbnail_url'];
        }
        $sql = 'UPDATE live_courses SET
            title = ?, title_en = ?, title_ar = ?, description = ?, teacher_id = ?, niveau_id = ?, matiere_id = ?,
            start_date = ?, end_date = ?, stream_key = ?, channel_name = ?, playback_url = ?, status = ?, max_participants = ?';
        $params = [
            $fields['title'],
            $fields['title_en'],
            $fields['title_ar'],
            $fields['description'],
            $fields['teacher_id'],
            $fields['niveau_id'],
            $fields['matiere_id'],
            $fields['start_date'],
            $fields['end_date'],
            $fields['stream_key'],
            $fields['stream_key'],
            $fields['playback_url'],
            $fields['status'],
            $fields['max_participants'],
        ];
        if (isset($fields['thumbnail_url'])) {
            $sql .= ', thumbnail_url = ?';
            $params[] = $fields['thumbnail_url'];
        }
        $sql .= ' WHERE id = ? AND school_id = ?';
        $params[] = $id;
        $params[] = $schoolId;
        $pdo->prepare($sql)->execute($params);
        Response::success(['ok' => true]);
    }

    public function destroy(Request $request): void
    {
        if ($this->role($request) !== 'admin') {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $pdo->prepare(
            'UPDATE live_courses SET status = ? WHERE id = ? AND school_id = ?'
        )->execute([self::OFFLINE, $id, $schoolId]);
        Response::success(['ok' => true]);
    }

    public function enroll(Request $request): void
    {
        $r = $this->role($request);
        if ($r !== 'etudiant' && $r !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $userId = $this->userId($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st->execute([$id, $schoolId]);
        $course = $st->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        $chk = $pdo->prepare(
            'SELECT id FROM live_course_enrollments WHERE live_course_id = ? AND user_id = ? LIMIT 1'
        );
        $chk->execute([$id, $userId]);
        if ($chk->fetch()) {
            Response::error('Déjà inscrit', 422);
        }
        $cntSt = $pdo->prepare('SELECT COUNT(*) FROM live_course_enrollments WHERE live_course_id = ?');
        $cntSt->execute([$id]);
        $cnt = (int) $cntSt->fetchColumn();
        if ($cnt >= (int) $course['max_participants']) {
            Response::error('Places complètes', 422);
        }
        $pdo->prepare(
            'INSERT INTO live_course_enrollments (live_course_id, user_id) VALUES (?, ?)'
        )->execute([$id, $userId]);
        Response::success(['ok' => true], 201);
    }

    public function start(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $role = $this->role($request);
        $sub = $this->userId($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st->execute([$id, $schoolId]);
        $course = $st->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        if ($role === 'prof' && (int) $course['teacher_id'] !== $sub) {
            Response::error('Accès refusé', 403);
        }
        if ($role !== 'admin' && $role !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $pdo->prepare(
            "UPDATE live_courses SET status = ?, updated_at = NOW() WHERE id = ? AND school_id = ?"
        )->execute([self::LIVE, $id, $schoolId]);
        $this->setLiveStatusCache((string) ($course['stream_key'] ?? $course['channel_name'] ?? ''), self::LIVE);
        $this->sendFcmToUsers(
            $this->enrolledUserIds($pdo, $id),
            '🔴 Cours live',
            'Le cours live a commencé',
            [
                'type' => 'started',
                'course_id' => (string) $id,
                'stream_key' => (string) ($course['stream_key'] ?? ''),
                'playback_url' => (string) ($course['playback_url'] ?? ''),
            ]
        );
        Response::success(['ok' => true]);
    }

    public function end(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $role = $this->role($request);
        $sub = $this->userId($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st->execute([$id, $schoolId]);
        $course = $st->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        if ($role === 'prof' && (int) $course['teacher_id'] !== $sub) {
            Response::error('Accès refusé', 403);
        }
        if ($role !== 'admin' && $role !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $pdo->prepare(
            "UPDATE live_courses SET status = ?, updated_at = NOW() WHERE id = ? AND school_id = ?"
        )->execute([self::OFFLINE, $id, $schoolId]);
        $this->setLiveStatusCache((string) ($course['stream_key'] ?? $course['channel_name'] ?? ''), self::OFFLINE);
        $this->sendFcmToUsers(
            $this->enrolledUserIds($pdo, $id),
            'Cours live',
            'Le cours live est terminé',
            [
                'type' => 'finished',
                'course_id' => (string) $id,
                'stream_key' => (string) ($course['stream_key'] ?? ''),
                'playback_url' => (string) ($course['playback_url'] ?? ''),
            ]
        );
        Response::success(['ok' => true]);
    }

    public function enrolled(Request $request): void
    {
        $role = $this->role($request);
        if ($role !== 'admin' && $role !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $chk = $pdo->prepare('SELECT id FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $chk->execute([$id, $schoolId]);
        if (!$chk->fetch()) {
            Response::error('Cours introuvable', 404);
        }
        $st = $pdo->prepare(
            'SELECT e.*, u.nom, u.prenom, u.email, u.photo
             FROM live_course_enrollments e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.live_course_id = ?
             ORDER BY e.enrolled_at DESC'
        );
        $st->execute([$id]);
        Response::success(['users' => $st->fetchAll()]);
    }

    public function attendance(Request $request): void
    {
        $role = $this->role($request);
        if ($role !== 'admin' && $role !== 'prof') {
            Response::error('Accès refusé', 403);
        }
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'user_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $chk = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $chk->execute([$id, $schoolId]);
        $course = $chk->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        if ($role === 'prof') {
            $sub = $this->userId($request);
            if ((int) $course['teacher_id'] !== $sub) {
                Response::error('Accès refusé', 403);
            }
        }
        $uid = (int) $body['user_id'];
        $pdo->prepare(
            'UPDATE live_course_enrollments SET
                attended = 1,
                joined_at = COALESCE(?, joined_at),
                left_at = ?
             WHERE live_course_id = ? AND user_id = ?'
        )->execute([
            isset($body['joined_at']) ? (string) $body['joined_at'] : null,
            isset($body['left_at']) ? (string) $body['left_at'] : null,
            $id,
            $uid,
        ]);
        Response::success(['ok' => true]);
    }

    public function signedPlayback(Request $request): void
    {
        $schoolId = $this->schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st->execute([$id, $schoolId]);
        $course = $st->fetch();
        if (!$course) {
            Response::error('Cours introuvable', 404);
        }
        $userId = $this->userId($request);
        $role = $this->role($request);
        $isAdmin = $role === 'admin';
        $isTeacher = (int) ($course['teacher_id'] ?? 0) === $userId;
        $isEnrolled = false;
        if (!$isAdmin && !$isTeacher) {
            $enr = $pdo->prepare(
                'SELECT id FROM live_course_enrollments WHERE live_course_id = ? AND user_id = ? LIMIT 1'
            );
            $enr->execute([$id, $userId]);
            $isEnrolled = (bool) $enr->fetch();
        }
        if (!$isAdmin && !$isTeacher && !$isEnrolled) {
            Response::error('Accès live réservé aux inscrits', 403);
        }

        $this->maybeSyncCourseStatus($pdo, $id);
        $st2 = $pdo->prepare('SELECT * FROM live_courses WHERE id = ? AND school_id = ? LIMIT 1');
        $st2->execute([$id, $schoolId]);
        $course = $st2->fetch() ?: $course;

        $status = $this->normalizeStatus((string) ($course['status'] ?? ''));
        if ($status !== self::LIVE) {
            Response::error('Le direct est hors ligne', 409);
        }

        $streamKey = trim((string) ($course['stream_key'] ?? $course['channel_name'] ?? ''));
        if ($streamKey === '') {
            Response::error('Stream key manquante', 422);
        }
        $playback = trim((string) ($course['playback_url'] ?? ''));
        if ($playback === '') {
            $playback = $this->playbackPathFromStreamKey($this->normalizeStreamKey($streamKey));
        }
        $absolute = $this->absolutePlaybackUrl($playback);
        $parts = parse_url($absolute);
        $path = (string) ($parts['path'] ?? '');
        if ($path === '') {
            Response::error('Playback URL invalide', 500);
        }

        $secret = $this->signingSecret();
        if ($secret === '') {
            Response::error('LIVE_SIGNING_SECRET non configuré', 503);
        }
        $ttl = max(30, (int) ($_ENV['LIVE_SIGN_TTL'] ?? 3600));
        $expires = time() + $ttl;
        $token = $this->createStreamToken($userId, $this->normalizeStreamKey($streamKey), $expires);
        $glue = str_contains($absolute, '?') ? '&' : '?';
        $signedUrl = $absolute . $glue . http_build_query([
            'token' => $token,
            'expires' => $expires,
        ]);

        Response::success([
            'course_id' => $id,
            'status' => $status,
            'stream_key' => $streamKey,
            'playback_url' => $playback,
            'signed_playback_url' => $signedUrl,
            'token' => $token,
            'expires' => $expires,
            'expires_at' => date('c', $expires),
        ]);
    }

    public function verifyStream(Request $request): void
    {
        $mode = strtolower(trim((string) ($request->query['mode'] ?? 'hls')));
        if ($mode === 'ws') {
            $this->verifyStreamForWebSocket($request);
            return;
        }
        $this->assertVerifyAuthRequest($request);
        $token = trim((string) ($request->query['token'] ?? ''));
        $expires = (int) ($request->query['expires'] ?? 0);
        if ($token === '' || $expires <= 0 || $expires < time()) {
            $this->denyVerify($request, 'missing_or_expired', ['expires' => $expires]);
        }
        $payload = $this->decodeAndValidateStreamToken($token, $expires);
        if ($payload === null) {
            $this->denyVerify($request, 'invalid_token');
        }
        $originalUri = trim((string) ($request->header('X-Original-URI') ?? ''));
        if ($originalUri === '') {
            $originalUri = trim((string) ($request->query['path'] ?? ''));
        }
        $requestedPath = (string) (parse_url($originalUri, PHP_URL_PATH) ?? '');
        if ($requestedPath !== '') {
            $requestedStreamKey = $this->streamKeyFromHlsPath($requestedPath);
            if ($requestedStreamKey === null || $requestedStreamKey !== $payload['stream_key']) {
                $this->denyVerify($request, 'stream_key_mismatch', [
                    'requested_path' => $requestedPath,
                    'token_stream_key' => $payload['stream_key'],
                ]);
            }
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT id, teacher_id, status FROM live_courses WHERE stream_key = ? LIMIT 1');
        $st->execute([$payload['stream_key']]);
        $course = $st->fetch();
        if (!$course) {
            $this->denyVerify($request, 'course_not_found', ['stream_key' => $payload['stream_key']]);
        }
        if ($this->normalizeStatus((string) ($course['status'] ?? '')) !== self::LIVE) {
            $this->denyVerify($request, 'course_not_live', ['course_id' => (int) $course['id']]);
        }
        $ok = $this->userCanAccessLiveCourse(
            $pdo,
            (int) $course['id'],
            (int) $course['teacher_id'],
            (int) $payload['uid']
        );
        if (!$ok) {
            $this->denyVerify($request, 'user_not_enrolled', [
                'course_id' => (int) $course['id'],
                'user_id' => (int) $payload['uid'],
            ]);
        }

        $this->logVerifyStream($request, 'allow', 'ok', [
            'course_id' => (int) $course['id'],
            'user_id' => (int) $payload['uid'],
            'stream_key' => $payload['stream_key'],
        ]);
        Response::success(['ok' => true]);
    }

    private function verifyStreamForWebSocket(Request $request): void
    {
        $streamKey = $this->normalizeStreamKey((string) ($request->query['stream_key'] ?? ''));
        $jwt = trim((string) ($request->query['token'] ?? ''));
        if ($streamKey === '' || $jwt === '') {
            $this->denyVerify($request, 'missing_stream_or_token');
        }
        try {
            $auth = JwtService::decodeAccess($jwt);
        } catch (\Throwable) {
            $this->denyVerify($request, 'invalid_access_token');
        }
        $uid = (int) ($auth->sub ?? 0);
        $schoolId = (int) ($auth->school_id ?? 0);
        if ($uid < 1) {
            $this->denyVerify($request, 'invalid_user');
        }
        if ($schoolId < 1) {
            $this->denyVerify($request, 'invalid_school');
        }

        $pdo = Database::pdo();
        if (preg_match('/^conv_(\d+)$/', $streamKey, $m)) {
            $this->verifyDmConversationForWebSocket(
                $pdo,
                $request,
                $uid,
                $schoolId,
                (int) $m[1],
                $streamKey
            );

            return;
        }
        $st = $pdo->prepare(
            'SELECT lc.id, lc.teacher_id, lc.status, u.nom, u.prenom, u.photo, u.role
             FROM live_courses lc
             INNER JOIN users u ON u.id = ?
             WHERE lc.stream_key = ? AND lc.school_id = ?
             LIMIT 1'
        );
        $st->execute([$uid, $streamKey, $schoolId]);
        $row = $st->fetch();
        if (!$row) {
            $resolved = $this->resolveTeacherLiveSessionWsUser($pdo, $uid, $schoolId, $streamKey);
            if ($resolved === null) {
                $this->denyVerify($request, 'stream_not_found_or_user_missing', ['stream_key' => $streamKey]);
            }
            $this->logVerifyStream($request, 'allow', 'ok_ws_teacher_live', [
                'stream_key' => $streamKey,
                'user_id' => $uid,
            ]);
            Response::success([
                'ok' => true,
                'mode' => 'ws',
                'stream_key' => $streamKey,
                'user' => $resolved,
            ]);

            return;
        }
        if ($this->normalizeStatus((string) ($row['status'] ?? '')) !== self::LIVE) {
            $this->denyVerify($request, 'course_not_live', ['stream_key' => $streamKey]);
        }
        $allowed = $this->userCanAccessLiveCourse(
            $pdo,
            (int) $row['id'],
            (int) $row['teacher_id'],
            $uid
        );
        if (!$allowed) {
            $this->denyVerify($request, 'user_not_enrolled', [
                'stream_key' => $streamKey,
                'user_id' => $uid,
            ]);
        }

        $name = trim((string) (($row['nom'] ?? '') . ' ' . ($row['prenom'] ?? '')));
        $this->logVerifyStream($request, 'allow', 'ok_ws', [
            'stream_key' => $streamKey,
            'user_id' => $uid,
        ]);
        Response::success([
            'ok' => true,
            'mode' => 'ws',
            'stream_key' => $streamKey,
            'user' => [
                'user_id' => $uid,
                'username' => $name !== '' ? $name : ('User ' . $uid),
                'avatar' => (string) ($row['photo'] ?? ''),
                'role' => strtolower((string) ($row['role'] ?? 'student')),
            ],
        ]);
    }

    /**
     * WebSocket auth for [teacher_live_sessions.agora_channel] rooms (tenant JWT).
     *
     * @return array{user_id:int, username:string, avatar:string, role:string}|null
     */
    private function resolveTeacherLiveSessionWsUser(PDO $pdo, int $uid, int $schoolId, string $streamKey): ?array
    {
        $st = $pdo->prepare(
            'SELECT tls.id, tls.groupe_id, tls.enseignant_id, tls.status
             FROM teacher_live_sessions tls
             WHERE tls.agora_channel = ?
             LIMIT 1'
        );
        $st->execute([$streamKey]);
        $sess = $st->fetch();
        if (!$sess || (($sess['status'] ?? '') === 'ended')) {
            return null;
        }

        $uSt = $pdo->prepare('SELECT nom, prenom, photo, role, school_id FROM users WHERE id = ? LIMIT 1');
        $uSt->execute([$uid]);
        $uRow = $uSt->fetch();
        if (!$uRow) {
            return null;
        }

        $dbSchool = $uRow['school_id'];
        if ($schoolId >= 1 && $dbSchool !== null && (int) $dbSchool !== $schoolId) {
            return null;
        }

        $role = strtolower((string) ($uRow['role'] ?? ''));
        $gid = (int) ($sess['groupe_id'] ?? 0);
        $ensId = (int) ($sess['enseignant_id'] ?? 0);

        if (in_array($role, ['etudiant', 'student', 'eleve'], true)) {
            $chk = $pdo->prepare('SELECT 1 FROM etudiants WHERE user_id = ? AND groupe_id = ? LIMIT 1');
            $chk->execute([$uid, $gid]);
            if (!$chk->fetch()) {
                return null;
            }
        } elseif (in_array($role, ['prof', 'teacher', 'school_admin', 'admin'], true)) {
            $chk = $pdo->prepare('SELECT 1 FROM enseignants WHERE user_id = ? AND id = ? LIMIT 1');
            $chk->execute([$uid, $ensId]);
            if (!$chk->fetch()) {
                return null;
            }
        } else {
            return null;
        }

        $name = trim((string) (($uRow['prenom'] ?? '') . ' ' . ($uRow['nom'] ?? '')));

        return [
            'user_id' => $uid,
            'username' => $name !== '' ? $name : ('User ' . $uid),
            'avatar' => (string) ($uRow['photo'] ?? ''),
            'role' => $role,
        ];
    }

    /**
     * WebSocket auth for DM rooms (stream_key conv_{conversation_id}, normalized lowercase).
     */
    private function verifyDmConversationForWebSocket(
        PDO $pdo,
        Request $request,
        int $uid,
        int $schoolId,
        int $conversationId,
        string $streamKey
    ): void {
        try {
            $cSt = $pdo->prepare(
                'SELECT tc.id, tc.teacher_id, tc.participant_id, tc.participant_role
                 FROM teacher_conversations tc
                 WHERE tc.id = ? LIMIT 1'
            );
            $cSt->execute([$conversationId]);
            $conv = $cSt->fetch();
            if (!$conv) {
                $this->denyVerify($request, 'conversation_not_found', ['conversation_id' => $conversationId]);
            }
            $uSt = $pdo->prepare('SELECT id, nom, prenom, photo, role, school_id FROM users WHERE id = ? LIMIT 1');
            $uSt->execute([$uid]);
            $uRow = $uSt->fetch();
            if (!$uRow) {
                $this->denyVerify($request, 'invalid_user');
            }
            $dbSchool = $uRow['school_id'];
            if ($schoolId >= 1 && $dbSchool !== null && (int) $dbSchool !== $schoolId) {
                $this->denyVerify($request, 'school_mismatch');
            }
            $role = strtolower((string) ($uRow['role'] ?? ''));
            $display = trim((string) (($uRow['prenom'] ?? '') . ' ' . ($uRow['nom'] ?? '')));

            $teacherEnsId = (int) ($conv['teacher_id'] ?? 0);
            $partId = (int) ($conv['participant_id'] ?? 0);
            $partRole = (string) ($conv['participant_role'] ?? '');

            if (in_array($role, ['etudiant', 'student', 'eleve'], true)) {
                $eSt = $pdo->prepare('SELECT id FROM etudiants WHERE user_id = ? AND id = ? LIMIT 1');
                $eSt->execute([$uid, $partId]);
                if (!$eSt->fetch() || $partRole !== 'student') {
                    $this->denyVerify($request, 'not_conversation_participant');
                }
            } elseif (in_array($role, ['prof', 'teacher', 'school_admin', 'admin'], true)) {
                $ensSt = $pdo->prepare('SELECT id FROM enseignants WHERE user_id = ? AND id = ? LIMIT 1');
                $ensSt->execute([$uid, $teacherEnsId]);
                if (!$ensSt->fetch()) {
                    $this->denyVerify($request, 'not_conversation_teacher');
                }
            } else {
                $this->denyVerify($request, 'role_not_allowed');
            }

            $this->logVerifyStream($request, 'allow', 'ok_ws_dm', [
                'stream_key' => $streamKey,
                'user_id' => $uid,
            ]);
            Response::success([
                'ok' => true,
                'mode' => 'ws',
                'stream_key' => $streamKey,
                'user' => [
                    'user_id' => $uid,
                    'username' => $display !== '' ? $display : ('User ' . $uid),
                    'avatar' => (string) ($uRow['photo'] ?? ''),
                    'role' => $role,
                ],
            ]);
        } catch (\Throwable) {
            $this->denyVerify($request, 'dm_verify_error');
        }
    }

    public function autoUpdate(Request $request): void
    {
        $this->assertCronSecret($request);
        $pdo = Database::pdo();
        $now = time();
        $scanned = 0;
        $changed = 0;
        $st = $pdo->query('SELECT id, stream_key, playback_url, channel_name, status FROM live_courses');
        foreach ($st->fetchAll() as $row) {
            ++$scanned;
            $next = $this->isStreamActive($row) ? self::LIVE : self::OFFLINE;
            $curr = $this->normalizeStatus((string) ($row['status'] ?? ''));
            if ($next === $curr) {
                continue;
            }
            ++$changed;
            $id = (int) $row['id'];
            $pdo->prepare('UPDATE live_courses SET status = ?, updated_at = NOW() WHERE id = ?')
                ->execute([$next, $id]);
            $this->setLiveStatusCache((string) ($row['stream_key'] ?? $row['channel_name'] ?? ''), $next);
            if ($next === self::LIVE) {
                $this->sendLiveNotification($id, 'started', $pdo);
            } else {
                $this->sendLiveNotification($id, 'finished', $pdo);
            }
        }
        Response::success(['ok' => true, 'ts' => $now, 'scanned' => $scanned, 'changed' => $changed]);
    }
}
