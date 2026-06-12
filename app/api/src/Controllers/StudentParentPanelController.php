<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\LiveChatRedisPublisher;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

/**
 * Student / parent read APIs for Teacher Panel ecosystem (`/api/student/*`, `/api/parent/*`).
 */
final class StudentParentPanelController
{
    /**
     * GET /api/student/dashboard/summary — aggregated home data for centre élève.
     *
     * @return never
     */
    public function studentDashboardSummary(Request $request): void
    {
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);
        $userId = (int) ($etu['user_id'] ?? 0);

        $studentPayload = [
            'id' => $eid,
            'name' => '',
            'avatar_initials' => '?',
        ];
        try {
            $st = $pdo->prepare(
                'SELECT u.prenom, u.nom FROM users u WHERE u.id = ? LIMIT 1'
            );
            $st->execute([$userId]);
            $u = $st->fetch();
            if ($u) {
                $prenom = trim((string) ($u['prenom'] ?? ''));
                $nom = trim((string) ($u['nom'] ?? ''));
                $studentPayload['name'] = trim($prenom . ' ' . $nom);
                $studentPayload['avatar_initials'] = $this->initialsFromName($prenom, $nom);
            }
        } catch (\Throwable) {
            // keep defaults
        }

        $todayClasses = [];
        $groups = [];
        $recentLessons = [];
        $upcomingHomework = [];
        $progress = [
            'attendance_pct' => null,
            'avg_grade' => null,
            'homework_completion_pct' => null,
        ];

        if ($gid > 0) {
            try {
                $st = $pdo->prepare(
                    'SELECT tls.id, tls.title, tls.starts_at, tls.status,
                            COALESCE(m.nom, tls.title) AS subject_name,
                            TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                     FROM teacher_live_sessions tls
                     INNER JOIN groupes g ON g.id = tls.groupe_id
                     LEFT JOIN matieres m ON m.id = g.matiere_id
                     INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                     INNER JOIN users tu ON tu.id = ens.user_id
                     WHERE tls.groupe_id = ?
                       AND DATE(tls.starts_at) = CURDATE()
                     ORDER BY tls.starts_at ASC'
                );
                $st->execute([$gid]);
                foreach ($st->fetchAll() as $row) {
                    $ts = strtotime((string) ($row['starts_at'] ?? ''));
                    $todayClasses[] = [
                        'id' => (int) $row['id'],
                        'subject' => (string) ($row['subject_name'] ?? ''),
                        'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                        'start_time' => $ts ? date('H:i', $ts) : '',
                        'is_live_now' => (($row['status'] ?? '') === 'live'),
                    ];
                }
            } catch (\Throwable) {
                $todayClasses = [];
            }

            try {
                $st = $pdo->prepare(
                    'SELECT g.id, g.nom AS groupe_nom, g.matiere_id,
                            COALESCE(m.nom, g.nom) AS subject_name,
                            TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                            (
                              SELECT tls.starts_at
                              FROM teacher_live_sessions tls
                              WHERE tls.groupe_id = g.id
                                AND tls.starts_at >= NOW()
                                AND tls.status <> \'ended\'
                              ORDER BY tls.starts_at ASC
                              LIMIT 1
                            ) AS next_session
                     FROM groupes g
                     LEFT JOIN matieres m ON m.id = g.matiere_id
                     INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                     INNER JOIN users tu ON tu.id = ens.user_id
                     WHERE g.id = ?'
                );
                $st->execute([$gid]);
                $grow = $st->fetch();
                if ($grow) {
                    $mid = (int) ($grow['matiere_id'] ?? 0);
                    $groups[] = [
                        'id' => (int) $grow['id'],
                        'name' => (string) ($grow['groupe_nom'] ?? ''),
                        'subject' => (string) ($grow['subject_name'] ?? ''),
                        'teacher_name' => trim((string) ($grow['teacher_name'] ?? '')),
                        'color_index' => $mid > 0 ? ($mid % 4) : ((int) $grow['id'] % 4),
                        'next_session' => $this->formatNextSession($grow['next_session'] ?? null),
                    ];
                }
            } catch (\Throwable) {
                $groups = [];
            }

            try {
                $st = $pdo->prepare(
                    'SELECT tl.id, tl.title, tl.lesson_date, tl.created_at, tl.file_path,
                            COALESCE(m.nom, g.nom) AS subject_name
                     FROM teacher_lessons tl
                     INNER JOIN groupes g ON g.id = tl.groupe_id
                     LEFT JOIN matieres m ON m.id = g.matiere_id
                     WHERE tl.groupe_id = ?
                     ORDER BY tl.lesson_date DESC, tl.id DESC
                     LIMIT 3'
                );
                $st->execute([$gid]);
                $threshold = time() - 48 * 3600;
                foreach ($st->fetchAll() as $row) {
                    $createdTs = strtotime((string) ($row['created_at'] ?? ''));
                    $lessonTs = strtotime((string) ($row['lesson_date'] ?? ''));
                    $recentLessons[] = [
                        'id' => (int) $row['id'],
                        'title' => (string) ($row['title'] ?? ''),
                        'subject' => (string) ($row['subject_name'] ?? ''),
                        'date' => $lessonTs ? date('Y-m-d', $lessonTs) : '',
                        'is_new' => ($createdTs && $createdTs >= $threshold),
                        'attachment_count' => !empty($row['file_path']) ? 1 : 0,
                    ];
                }
            } catch (\Throwable) {
                $recentLessons = [];
            }

            try {
                $st = $pdo->prepare(
                    'SELECT th.id, th.title, th.due_date,
                            COALESCE(m.nom, g.nom, \'\') AS subject_name
                     FROM teacher_homework th
                     INNER JOIN groupes g ON g.id = th.groupe_id
                     LEFT JOIN matieres m ON m.id = g.matiere_id
                     WHERE th.groupe_id = ?
                     ORDER BY
                       CASE
                         WHEN th.due_date IS NULL THEN 2
                         WHEN th.due_date < CURDATE() THEN 0
                         WHEN th.due_date = CURDATE() THEN 1
                         ELSE 2
                       END,
                       th.due_date ASC
                     LIMIT 2'
                );
                $st->execute([$gid]);
                foreach ($st->fetchAll() as $row) {
                    $due = $row['due_date'] ?? null;
                    $upcomingHomework[] = [
                        'id' => (int) $row['id'],
                        'title' => (string) ($row['title'] ?? ''),
                        'subject' => (string) ($row['subject_name'] ?? ''),
                        'due_date' => $due !== null && $due !== '' ? (string) $due : '',
                        'status' => 'Pending',
                    ];
                }
            } catch (\Throwable) {
                $upcomingHomework = [];
            }
        }

        try {
            $st = $pdo->prepare(
                'SELECT ROUND(
                    SUM(CASE WHEN status = \'present\' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 1
                ) FROM teacher_attendance_marks WHERE etudiant_id = ?'
            );
            $st->execute([$eid]);
            $pct = $st->fetchColumn();
            if ($pct !== null && $pct !== false && $pct !== '') {
                $progress['attendance_pct'] = round((float) $pct, 1);
            }
        } catch (\Throwable) {
            // leave null
        }

        try {
            $st = $pdo->prepare(
                'SELECT ROUND(AVG((score / NULLIF(max_score, 0)) * 20), 2)
                 FROM teacher_grade_entries WHERE etudiant_id = ?'
            );
            $st->execute([$eid]);
            $avg = $st->fetchColumn();
            if ($avg !== null && $avg !== false && $avg !== '') {
                $progress['avg_grade'] = round((float) $avg, 2);
            }
        } catch (\Throwable) {
            // leave null
        }

        try {
            $st = $pdo->prepare(
                'SELECT COUNT(*) FROM teacher_homework WHERE groupe_id = ? AND groupe_id IS NOT NULL'
            );
            $st->execute([$gid]);
            $hwTotal = (int) ($st->fetchColumn() ?: 0);
            if ($hwTotal === 0) {
                $progress['homework_completion_pct'] = 100.0;
            } elseif ($this->teacherHomeworkSubmissionsTableExists($pdo)) {
                $doneSt = $pdo->prepare(
                    'SELECT COUNT(*) FROM teacher_homework_submissions WHERE etudiant_id = ?'
                );
                $doneSt->execute([$eid]);
                $done = (int) ($doneSt->fetchColumn() ?: 0);
                $progress['homework_completion_pct'] = (float) min(
                    100,
                    max(0, (int) round($done * 100 / $hwTotal))
                );
            }
        } catch (\Throwable) {
            // leave null
        }

        Response::success([
            'student' => $studentPayload,
            'today_classes' => $todayClasses,
            'groups' => $groups,
            'recent_lessons' => $recentLessons,
            'upcoming_homework' => $upcomingHomework,
            'progress' => $progress,
        ]);
    }

    /**
     * GET /api/student/lessons — enriched lesson rows for centre élève lists.
     *
     * Optional query: group_id | groupe_id (must match the student's groupe).
     *
     * @return never
     */
    public function studentLessons(Request $request): void
    {
        $filterGid = (int) ($request->query['group_id'] ?? $request->query['groupe_id'] ?? 0);
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $gid = (int) ($etu['groupe_id'] ?? 0);
        if ($filterGid > 0 && $filterGid !== $gid) {
            Response::error('Groupe non autorisé', 403);
        }
        if ($gid <= 0) {
            Response::success(['items' => []]);

            return;
        }
        $targetGid = $filterGid > 0 ? $filterGid : $gid;

        $threshold = time() - 48 * 3600;
        try {
            $sql = 'SELECT tl.id, tl.title, tl.lesson_date, tl.created_at, tl.file_path, tl.mime_type,
                           tl.groupe_id,
                           g.matiere_id AS groupe_matiere_id,
                           g.nom AS group_name,
                           COALESCE(m.nom, g.nom) AS subject_name,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                    FROM teacher_lessons tl
                    INNER JOIN groupes g ON g.id = tl.groupe_id
                    LEFT JOIN matieres m ON m.id = g.matiere_id
                    INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    WHERE tl.groupe_id = ?
                    ORDER BY tl.lesson_date DESC, tl.id DESC';

            $st = $pdo->prepare($sql);
            $st->execute([$targetGid]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $counts = $this->lessonAttachmentCounts(
                    (string) ($row['file_path'] ?? ''),
                    (string) ($row['mime_type'] ?? '')
                );
                $gidRow = (int) ($row['groupe_id'] ?? 0);
                $matiereId = (int) ($row['groupe_matiere_id'] ?? 0);
                $colorIndex = $matiereId > 0 ? ($matiereId % 4) : ($gidRow % 4);
                $createdTs = strtotime((string) ($row['created_at'] ?? ''));
                $items[] = [
                    'id' => (int) $row['id'],
                    'group_id' => $gidRow,
                    'title' => (string) ($row['title'] ?? ''),
                    'subject' => (string) ($row['subject_name'] ?? ''),
                    'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                    'date' => $this->lessonDateYmd($row['lesson_date'] ?? null),
                    'is_new' => ($createdTs && $createdTs >= $threshold),
                    'pdf_count' => $counts['pdf'],
                    'video_count' => $counts['video'],
                    'file_count' => $counts['file'],
                    'group_name' => (string) ($row['group_name'] ?? ''),
                    'color_index' => $colorIndex,
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/student/lessons/{id}
     *
     * @return never
     */
    public function studentLessonDetail(Request $request): void
    {
        $lid = (int) ($request->routeParams['id'] ?? 0);
        if ($lid <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);

        try {
            $st = $pdo->prepare(
                'SELECT tl.*, g.nom AS group_name, g.matiere_id AS groupe_matiere_id,
                        COALESCE(m.nom, g.nom) AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                 FROM teacher_lessons tl
                 INNER JOIN groupes g ON g.id = tl.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                 INNER JOIN users tu ON tu.id = ens.user_id
                 WHERE tl.id = ? LIMIT 1'
            );
            $st->execute([$lid]);
            $row = $st->fetch();
            if (!$row || (int) ($row['groupe_id'] ?? 0) !== $gid) {
                Response::error('Leçon introuvable', 404);
            }

            $isRead = false;
            if ($this->teacherLessonReadsTableExists($pdo)) {
                $r = $pdo->prepare(
                    'SELECT 1 FROM teacher_lesson_reads WHERE lesson_id = ? AND etudiant_id = ? LIMIT 1'
                );
                $r->execute([$lid, $eid]);
                $isRead = (bool) $r->fetch();
            }

            $attachments = $this->buildLessonAttachments($row);

            $gmid = (int) ($row['groupe_id'] ?? 0);
            $matiereId = (int) ($row['groupe_matiere_id'] ?? 0);
            $colorIdx = $matiereId > 0 ? ($matiereId % 4) : ($gmid % 4);

            Response::success([
                'id' => (int) $row['id'],
                'group_id' => $gmid,
                'title' => (string) ($row['title'] ?? ''),
                'subject' => (string) ($row['subject_name'] ?? ''),
                'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                'group_name' => (string) ($row['group_name'] ?? ''),
                'date' => $this->lessonDateYmd($row['lesson_date'] ?? null),
                'description' => (string) ($row['description'] ?? ''),
                'attachments' => $attachments,
                'is_read' => $isRead,
                'color_index' => $colorIdx,
            ]);
        } catch (\Throwable) {
            Response::error('Leçon indisponible', 503);
        }
    }

    /**
     * POST /api/student/lessons/{id}/read
     *
     * @return never
     */
    public function studentLessonMarkRead(Request $request): void
    {
        $lid = (int) ($request->routeParams['id'] ?? 0);
        if ($lid <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);

        try {
            $st = $pdo->prepare('SELECT groupe_id FROM teacher_lessons WHERE id = ? LIMIT 1');
            $st->execute([$lid]);
            $lg = $st->fetchColumn();
            if (!$lg || (int) $lg !== $gid) {
                Response::error('Leçon introuvable', 404);
            }
        } catch (\Throwable) {
            Response::error('Leçon introuvable', 404);
        }

        if (!$this->teacherLessonReadsTableExists($pdo)) {
            Response::success(['saved' => true, 'warning' => 'reads_table_missing']);
        }

        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_lesson_reads (etudiant_id, lesson_id, read_at)
                 VALUES (?, ?, NOW())
                 ON DUPLICATE KEY UPDATE read_at = VALUES(read_at)'
            );
            $ins->execute([$eid, $lid]);
            Response::success(['saved' => true]);
        } catch (\Throwable) {
            Response::error('Impossible d\'enregistrer', 503);
        }
    }

    /**
     * @return array{pdf:int,video:int,file:int}
     */
    private function lessonAttachmentCounts(string $path, string $mime): array
    {
        $path = trim($path);
        if ($path === '') {
            return ['pdf' => 0, 'video' => 0, 'file' => 0];
        }
        $m = strtolower($mime);
        $isPdf = str_contains($m, 'pdf') || preg_match('/\.pdf$/i', $path) === 1;
        $isVideo = str_starts_with($m, 'video/')
            || preg_match('/\.(mp4|webm|mov|m4v|mkv)$/i', $path) === 1;

        if ($isPdf) {
            return ['pdf' => 1, 'video' => 0, 'file' => 1];
        }
        if ($isVideo) {
            return ['pdf' => 0, 'video' => 1, 'file' => 1];
        }

        return ['pdf' => 0, 'video' => 0, 'file' => 1];
    }

    private function lessonDateYmd(mixed $lessonDate): string
    {
        if ($lessonDate === null || $lessonDate === '') {
            return '';
        }
        $ts = strtotime((string) $lessonDate);

        return $ts ? date('Y-m-d', $ts) : '';
    }

    private function teacherLessonReadsTableExists(PDO $pdo): bool
    {
        try {
            $st = $pdo->query(
                "SHOW TABLES LIKE 'teacher_lesson_reads'"
            );

            return (bool) $st->fetchColumn();
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * @param array<string, mixed> $lessonRow
     * @return list<array<string, mixed>>
     */
    private function buildLessonAttachments(array $lessonRow): array
    {
        $path = trim((string) ($lessonRow['file_path'] ?? ''));
        if ($path === '') {
            return [];
        }
        $mime = (string) ($lessonRow['mime_type'] ?? '');
        $type = 'file';
        $lm = strtolower($mime);
        if (str_contains($lm, 'pdf') || preg_match('/\.pdf$/i', $path) === 1) {
            $type = 'pdf';
        } elseif (str_starts_with($lm, 'video/')
            || preg_match('/\.(mp4|webm|mov|m4v|mkv)$/i', $path) === 1) {
            $type = 'video';
        }

        $name = basename(parse_url($path, PHP_URL_PATH) ?: $path);
        $size = 0;
        $fs = $this->lessonFsPath($path);
        if ($fs !== null && is_file($fs)) {
            $sz = @filesize($fs);
            $size = $sz !== false ? (int) $sz : 0;
        }

        return [[
            'id' => 'primary',
            'name' => $name !== '' ? $name : 'attachment',
            'type' => $type,
            'url' => str_starts_with($path, '/') ? $path : '/' . $path,
            'size' => $size,
        ]];
    }

    private function lessonFsPath(string $webRelative): ?string
    {
        $webRelative = ltrim($webRelative, '/');
        if ($webRelative === '' || ! str_starts_with($webRelative, 'storage/')) {
            return null;
        }

        return dirname(__DIR__, 2) . '/' . $webRelative;
    }

    public function studentLive(Request $request): void
    {
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $gid = (int) ($etu['groupe_id'] ?? 0);
        $empty = ['live_now' => [], 'today' => [], 'upcoming' => []];
        if ($gid <= 0) {
            Response::success($empty);

            return;
        }

        $liveNow = [];
        $today = [];
        $upcoming = [];

        try {
            $hasCounter = $this->teacherLiveSessionsHasStudentCountColumn($pdo);

            $counterSel = $hasCounter ? 'COALESCE(tls.student_count, 0)' : '0';

            $joinSql = 'FROM teacher_live_sessions tls
                INNER JOIN groupes g ON g.id = tls.groupe_id
                LEFT JOIN matieres m ON m.id = g.matiere_id
                INNER JOIN enseignants ens ON ens.id = tls.enseignant_id
                INNER JOIN users tu ON tu.id = ens.user_id
                WHERE tls.groupe_id = ? ';

            $stLive = $pdo->prepare(
                'SELECT tls.id, tls.title, tls.starts_at, tls.duration_minutes, tls.status,
                        COALESCE(m.nom, g.nom, \'\') AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                        ' . $counterSel . ' AS student_count '
                    . $joinSql . " AND tls.status = 'live'
                ORDER BY tls.starts_at DESC LIMIT 20"
            );
            $stLive->execute([$gid]);
            foreach ($stLive->fetchAll() as $row) {
                $liveNow[] = $this->mapStudentLiveNowRow($row);
            }

            $stToday = $pdo->prepare(
                'SELECT tls.id, tls.title, tls.starts_at, tls.duration_minutes, tls.status,
                        COALESCE(m.nom, g.nom, \'\') AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name '
                    . $joinSql . " AND DATE(tls.starts_at) = CURDATE()
                      AND tls.status = 'scheduled'
                ORDER BY tls.starts_at ASC LIMIT 30"
            );
            $stToday->execute([$gid]);
            foreach ($stToday->fetchAll() as $row) {
                $today[] = $this->mapStudentLiveTodayRow($row);
            }

            $stUp = $pdo->prepare(
                'SELECT tls.id, tls.title, tls.starts_at, tls.duration_minutes, tls.status,
                        COALESCE(m.nom, g.nom, \'\') AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name '
                    . $joinSql . " AND DATE(tls.starts_at) > CURDATE()
                      AND tls.status <> 'ended'
                ORDER BY tls.starts_at ASC LIMIT 40"
            );
            $stUp->execute([$gid]);
            foreach ($stUp->fetchAll() as $row) {
                $upcoming[] = $this->mapStudentLiveUpcomingRow($row);
            }
        } catch (\Throwable) {
            Response::success($empty);

            return;
        }

        Response::success([
            'live_now' => $liveNow,
            'today' => $today,
            'upcoming' => $upcoming,
        ]);
    }

    private function teacherLiveSessionsHasStudentCountColumn(PDO $pdo): bool
    {
        try {
            $db = (string) $pdo->query('SELECT DATABASE()')->fetchColumn();
            $st = $pdo->prepare(
                'SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
                 WHERE TABLE_SCHEMA = ? AND TABLE_NAME = \'teacher_live_sessions\' AND COLUMN_NAME = \'student_count\''
            );
            $st->execute([$db]);

            return (int) $st->fetchColumn() > 0;
        } catch (\Throwable) {
            return false;
        }
    }

    /** @param array<string, mixed> $row */
    private function mapStudentLiveNowRow(array $row): array
    {
        $ts = strtotime((string) ($row['starts_at'] ?? ''));

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'subject' => (string) ($row['subject_name'] ?? ''),
            'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
            'start_time' => $ts ? date('H:i', $ts) : '',
            'student_count' => (int) ($row['student_count'] ?? 0),
        ];
    }

    /** @param array<string, mixed> $row */
    private function mapStudentLiveTodayRow(array $row): array
    {
        $ts = strtotime((string) ($row['starts_at'] ?? ''));
        $now = time();
        $soon = $ts > $now && ($ts - $now) <= 45 * 60;

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'subject' => (string) ($row['subject_name'] ?? ''),
            'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
            'start_time' => $ts ? date('H:i', $ts) : '',
            'duration_minutes' => (int) ($row['duration_minutes'] ?? 60),
            'status' => $soon ? 'starting_soon' : 'scheduled',
        ];
    }

    /** @param array<string, mixed> $row */
    private function mapStudentLiveUpcomingRow(array $row): array
    {
        $raw = (string) ($row['starts_at'] ?? '');
        $ts = strtotime($raw);

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'subject' => (string) ($row['subject_name'] ?? ''),
            'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
            'scheduled_at' => $ts ? date('c', $ts) : $raw,
            'duration_minutes' => (int) ($row['duration_minutes'] ?? 60),
        ];
    }

    public function studentAttendance(Request $request): void
    {
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        Response::success($this->attendancePayloadForEtudiant($pdo, $eid));
    }

    /**
     * Same shape as GET /api/student/attendance.
     *
     * @return array{summary: array<string, mixed>, by_month: list<array<string, mixed>>}
     */
    private function attendancePayloadForEtudiant(PDO $pdo, int $eid): array
    {
        try {
            $st = $pdo->prepare(
                'SELECT tam.session_date, tam.status,
                        g.id AS groupe_id, g.nom AS groupe_nom,
                        COALESCE(m.nom, g.nom, \'\') AS subject_name
                 FROM teacher_attendance_marks tam
                 INNER JOIN groupes g ON g.id = tam.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 WHERE tam.etudiant_id = ?
                 ORDER BY tam.session_date DESC, tam.id DESC
                 LIMIT 500'
            );
            $st->execute([$eid]);
            $rows = $st->fetchAll();
        } catch (\Throwable) {
            return [
                'summary' => [
                    'attendance_pct' => 0,
                    'total_sessions' => 0,
                    'present' => 0,
                    'late' => 0,
                    'absent' => 0,
                ],
                'by_month' => [],
            ];
        }

        $present = 0;
        $late = 0;
        $absent = 0;
        foreach ($rows as $r) {
            $stVal = strtolower((string) ($r['status'] ?? ''));
            if ($stVal === 'present') {
                ++$present;
            } elseif ($stVal === 'late') {
                ++$late;
            } else {
                ++$absent;
            }
        }
        $total = $present + $late + $absent;
        $pct = $total > 0 ? (int) round($present * 100 / $total) : 0;

        $byMonth = [];
        foreach ($rows as $r) {
            $sd = (string) ($r['session_date'] ?? '');
            if (strlen($sd) < 7) {
                continue;
            }
            $monthKey = substr($sd, 0, 7);
            if (!isset($byMonth[$monthKey])) {
                $byMonth[$monthKey] = [
                    'month' => $monthKey,
                    'sessions' => [],
                ];
            }
            $dateYmd = strlen($sd) >= 10 ? substr($sd, 0, 10) : $sd;
            $gn = trim((string) ($r['groupe_nom'] ?? ''));
            $byMonth[$monthKey]['sessions'][] = [
                'date' => $dateYmd,
                'subject' => (string) ($r['subject_name'] ?? ''),
                'status' => $this->studentAttendanceStatusApi((string) ($r['status'] ?? '')),
                'session_title' => $gn !== '' ? $gn : 'Session',
            ];
        }

        krsort($byMonth);
        $monthsList = [];
        foreach ($byMonth as $bucket) {
            usort(
                $bucket['sessions'],
                static fn (array $a, array $b): int => strcmp($b['date'], $a['date'])
            );
            $monthsList[] = $bucket;
        }

        return [
            'summary' => [
                'attendance_pct' => $pct,
                'total_sessions' => $total,
                'present' => $present,
                'late' => $late,
                'absent' => $absent,
            ],
            'by_month' => $monthsList,
        ];
    }

    public function studentGrades(Request $request): void
    {
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        Response::success($this->gradesPayloadForEtudiant($pdo, $eid));
    }

    /**
     * Same shape as GET /api/student/grades — reused for parents viewing a child.
     *
     * @return array{overall_average: float|null, subjects: list<array<string, mixed>>}
     */
    private function gradesPayloadForEtudiant(PDO $pdo, int $eid): array
    {
        try {
            $st = $pdo->prepare(
                'SELECT ge.*, g.nom AS group_name, g.matiere_id AS groupe_matiere_id
                 FROM teacher_grade_entries ge
                 INNER JOIN groupes g ON g.id = ge.groupe_id
                 WHERE ge.etudiant_id = ?
                 ORDER BY ge.created_at DESC'
            );
            $st->execute([$eid]);
            $rows = $st->fetchAll();
        } catch (\Throwable) {
            return [
                'overall_average' => null,
                'subjects' => [],
            ];
        }

        if ($rows === []) {
            return [
                'overall_average' => null,
                'subjects' => [],
            ];
        }

        $bySubject = [];
        $normSum = 0.0;
        $normCount = 0;

        foreach ($rows as $row) {
            $gid = (int) ($row['groupe_id'] ?? 0);
            $subj = trim((string) ($row['subject_label'] ?? ''));
            $key = $gid . "\0" . $subj;
            $score = (float) ($row['score'] ?? 0);
            $max = (float) ($row['max_score'] ?? 20);
            if ($max <= 0.0) {
                $max = 20.0;
            }
            $norm = $score / $max * 20.0;
            $normSum += $norm;
            ++$normCount;

            if (!isset($bySubject[$key])) {
                $mid = (int) ($row['groupe_matiere_id'] ?? 0);
                $colorIdx = $mid > 0 ? ($mid % 4) : ($gid % 4);
                $bySubject[$key] = [
                    'group_id' => $gid,
                    'group_name' => (string) ($row['group_name'] ?? ''),
                    'subject' => $subj !== '' ? $subj : '—',
                    'color_index' => $colorIdx,
                    'norm_scores' => [],
                    'exams' => [],
                ];
            }
            $bySubject[$key]['norm_scores'][] = $norm;

            $examLabel = trim((string) ($row['exam_label'] ?? ''));
            $classAvg = $this->gradeClassAverageNormalized(
                $pdo,
                $gid,
                (string) ($row['subject_label'] ?? ''),
                (string) ($row['exam_label'] ?? ''),
                (string) ($row['created_at'] ?? '')
            );

            $bySubject[$key]['exams'][] = [
                'id' => (int) ($row['id'] ?? 0),
                'title' => $examLabel !== '' ? $examLabel : ($subj !== '' ? $subj : 'Grade'),
                'date' => $this->gradeEntryDateYmd($row['created_at'] ?? null),
                'grade' => round($score, 2),
                'max_grade' => round($max, 2),
                'comment' => null,
                'status' => $this->gradeStatusFromNormalized($norm),
                'class_average' => $classAvg !== null ? round($classAvg, 1) : null,
            ];
        }

        $subjects = [];
        foreach ($bySubject as $bucket) {
            $norms = $bucket['norm_scores'];
            $subAvg = count($norms) > 0 ? array_sum($norms) / count($norms) : 0.0;
            unset($bucket['norm_scores']);
            $bucket['subject_average'] = round($subAvg, 1);
            usort(
                $bucket['exams'],
                static fn (array $a, array $b): int => strcmp($b['date'], $a['date'])
            );
            $bucket['exams'] = array_values($bucket['exams']);
            $subjects[] = $bucket;
        }

        usort($subjects, static fn (array $a, array $b): int => strcmp($a['subject'], $b['subject']));

        $overall = $normCount > 0 ? round($normSum / $normCount, 1) : null;

        return [
            'overall_average' => $overall,
            'subjects' => $subjects,
        ];
    }

    private function studentAttendanceStatusApi(string $raw): string
    {
        $s = strtolower(trim($raw));

        return match ($s) {
            'late' => 'late',
            'absent' => 'absent',
            default => 'present',
        };
    }

    private function gradeEntryDateYmd(mixed $createdAt): string
    {
        if ($createdAt === null || $createdAt === '') {
            return '';
        }
        $ts = strtotime((string) $createdAt);

        return $ts ? date('Y-m-d', $ts) : '';
    }

    /**
     * Average of classmates’ grades on the same assessment (/20 scale).
     */
    private function gradeClassAverageNormalized(
        PDO $pdo,
        int $groupeId,
        string $subjectLabel,
        string $examLabel,
        string $createdAt,
    ): ?float {
        $date = strlen($createdAt) >= 10 ? substr($createdAt, 0, 10) : '';
        if ($date === '') {
            return null;
        }
        try {
            $st = $pdo->prepare(
                'SELECT AVG(ge.score / NULLIF(ge.max_score, 0) * 20) AS avg_norm
                 FROM teacher_grade_entries ge
                 WHERE ge.groupe_id = ?
                   AND ge.subject_label = ?
                   AND ge.exam_label = ?
                   AND DATE(ge.created_at) = ?'
            );
            $st->execute([$groupeId, $subjectLabel, $examLabel, $date]);
            $v = $st->fetchColumn();
            if ($v === null || $v === false || $v === '') {
                return null;
            }

            return (float) $v;
        } catch (\Throwable) {
            return null;
        }
    }

    /** @param float $norm Grade normalized to /20 scale */
    private function gradeStatusFromNormalized(float $norm): string
    {
        if ($norm >= 14.0) {
            return 'pass';
        }
        if ($norm >= 10.0) {
            return 'average';
        }

        return 'at_risk';
    }

    /**
     * GET /api/student/homework — assignments for the student's group(s).
     *
     * @return never
     */
    public function studentHomeworkList(Request $request): void
    {
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);
        if ($gid <= 0) {
            Response::success(['items' => []]);

            return;
        }
        if (!$this->teacherHomeworkSubmissionsTableExists($pdo)) {
            if (!$this->teacherHomeworkTableExists($pdo)) {
                Response::success(['items' => []]);

                return;
            }
            try {
                $items = $this->fetchStudentHomeworkRowsWithoutSubmissionsTable($pdo, $gid);
                Response::success(['items' => $items]);
            } catch (\Throwable) {
                Response::success(['items' => []]);
            }

            return;
        }

        try {
            $sql = 'SELECT th.id, th.title, th.description, th.due_date,
                           COALESCE(m.nom, g.nom, \'\') AS subject_name,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                           hs.submitted_at AS sub_submitted_at,
                           hs.teacher_feedback AS sub_feedback,
                           (SELECT COUNT(*) FROM teacher_homework_submissions s2 WHERE s2.homework_id = th.id) AS submission_count,
                           (SELECT COUNT(*) FROM etudiants e WHERE e.groupe_id = th.groupe_id) AS total_students
                    FROM teacher_homework th
                    INNER JOIN groupes g ON g.id = th.groupe_id
                    LEFT JOIN matieres m ON m.id = g.matiere_id
                    INNER JOIN enseignants ens ON ens.id = th.enseignant_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    LEFT JOIN teacher_homework_submissions hs
                      ON hs.homework_id = th.id AND hs.etudiant_id = ?
                    WHERE th.groupe_id = ?
                    ORDER BY th.due_date IS NULL, th.due_date ASC, th.id DESC';

            $st = $pdo->prepare($sql);
            $st->execute([$eid, $gid]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $items[] = $this->mapStudentHomeworkListRow($row);
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/student/homework/{id}
     *
     * @return never
     */
    public function studentHomeworkDetail(Request $request): void
    {
        $hid = (int) ($request->routeParams['id'] ?? 0);
        if ($hid <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);

        try {
            $st = $pdo->prepare(
                'SELECT th.*, COALESCE(m.nom, g.nom, \'\') AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                 FROM teacher_homework th
                 INNER JOIN groupes g ON g.id = th.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 INNER JOIN enseignants ens ON ens.id = th.enseignant_id
                 INNER JOIN users tu ON tu.id = ens.user_id
                 WHERE th.id = ? LIMIT 1'
            );
            $st->execute([$hid]);
            $row = $st->fetch();
            if (!$row || (int) ($row['groupe_id'] ?? 0) !== $gid) {
                Response::error('Devoir introuvable', 404);
            }

            $sub = null;
            if ($this->teacherHomeworkSubmissionsTableExists($pdo)) {
                $s = $pdo->prepare(
                    'SELECT * FROM teacher_homework_submissions WHERE homework_id = ? AND etudiant_id = ? LIMIT 1'
                );
                $s->execute([$hid, $eid]);
                $sub = $s->fetch() ?: null;
            }

            $submissionCount = 0;
            $totalStudents = 0;
            if ($this->teacherHomeworkSubmissionsTableExists($pdo)) {
                $c1 = $pdo->prepare('SELECT COUNT(*) FROM teacher_homework_submissions WHERE homework_id = ?');
                $c1->execute([$hid]);
                $submissionCount = (int) ($c1->fetchColumn() ?: 0);
                $c2 = $pdo->prepare('SELECT COUNT(*) FROM etudiants WHERE groupe_id = ?');
                $c2->execute([(int) ($row['groupe_id'] ?? 0)]);
                $totalStudents = (int) ($c2->fetchColumn() ?: 0);
            }

            $payload = $this->mapStudentHomeworkDetailPayload($row, $sub, $submissionCount, $totalStudents);
            Response::success($payload);
        } catch (\Throwable) {
            Response::error('Devoir indisponible', 503);
        }
    }

    /**
     * POST /api/student/homework/{id}/submit — multipart: text_answer, file.
     *
     * @return never
     */
    public function studentHomeworkSubmit(Request $request): void
    {
        $hid = (int) ($request->routeParams['id'] ?? 0);
        if ($hid <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $gid = (int) ($etu['groupe_id'] ?? 0);

        if (!$this->teacherHomeworkSubmissionsTableExists($pdo)) {
            Response::error('Soumissions non configurées — exécutez docs/sql/30_homework_submissions.sql', 503);
        }

        try {
            $st = $pdo->prepare(
                'SELECT th.*, COALESCE(m.nom, g.nom, \'\') AS subject_name,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                 FROM teacher_homework th
                 INNER JOIN groupes g ON g.id = th.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 INNER JOIN enseignants ens ON ens.id = th.enseignant_id
                 INNER JOIN users tu ON tu.id = ens.user_id
                 WHERE th.id = ? LIMIT 1'
            );
            $st->execute([$hid]);
            $row = $st->fetch();
            if (!$row || (int) ($row['groupe_id'] ?? 0) !== $gid) {
                Response::error('Devoir introuvable', 404);
            }
        } catch (\Throwable) {
            Response::error('Devoir introuvable', 404);
        }

        $text = trim((string) ($_POST['text_answer'] ?? ''));
        $hasFile = isset($_FILES['file']) && is_array($_FILES['file'])
            && !empty($_FILES['file']['tmp_name'])
            && is_uploaded_file((string) $_FILES['file']['tmp_name']);

        $existing = null;
        try {
            $ex = $pdo->prepare(
                'SELECT * FROM teacher_homework_submissions WHERE homework_id = ? AND etudiant_id = ? LIMIT 1'
            );
            $ex->execute([$hid, $eid]);
            $existing = $ex->fetch() ?: null;
        } catch (\Throwable) {
            $existing = null;
        }

        if ($text === '' && !$hasFile && ($existing === null || (
            trim((string) ($existing['text_answer'] ?? '')) === ''
            && trim((string) ($existing['file_path'] ?? '')) === ''
        ))) {
            Response::error('Réponse texte ou fichier requis', 422);
        }

        $filePath = $existing !== null ? trim((string) ($existing['file_path'] ?? '')) : '';
        $fileName = $existing !== null ? trim((string) ($existing['file_name'] ?? '')) : '';
        if ($filePath === '') {
            $filePath = null;
        }
        if ($fileName === '') {
            $fileName = null;
        }

        if ($hasFile) {
            $tmp = (string) $_FILES['file']['tmp_name'];
            $size = (int) ($_FILES['file']['size'] ?? 0);
            $maxBytes = 25 * 1024 * 1024;
            if ($size > $maxBytes) {
                Response::error('Fichier trop volumineux (max 25 Mo)', 422);
            }
            $orig = (string) ($_FILES['file']['name'] ?? 'upload.bin');
            $safeBase = preg_replace('/[^a-zA-Z0-9._-]/', '_', basename($orig)) ?: 'upload.bin';
            $stored = bin2hex(random_bytes(8)) . '_' . $safeBase;

            $apiRoot = dirname(__DIR__, 2);
            $dir = $apiRoot . '/storage/uploads/homework_submissions';
            if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
                Response::error('Impossible d\'enregistrer le fichier', 503);
            }

            $full = $dir . '/' . $stored;
            if (!move_uploaded_file($tmp, $full)) {
                Response::error('Échec du téléversement', 503);
            }

            if ($filePath !== null) {
                $oldFs = $this->homeworkSubmissionFsPath($filePath);
                if ($oldFs !== null && is_file($oldFs)) {
                    @unlink($oldFs);
                }
            }

            $rel = 'storage/uploads/homework_submissions/' . $stored;
            $filePath = '/' . $rel;
            $fileName = $safeBase;
        }

        $textAnswer = $text !== '' ? $text : ($existing !== null ? (string) ($existing['text_answer'] ?? '') : '');
        if ($textAnswer === '' && ($filePath === null || $filePath === '')) {
            Response::error('Réponse texte ou fichier requis', 422);
        }

        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_homework_submissions
                    (homework_id, etudiant_id, text_answer, file_path, file_name)
                 VALUES (?,?,?,?,?)
                 ON DUPLICATE KEY UPDATE
                    text_answer = VALUES(text_answer),
                    file_path = VALUES(file_path),
                    file_name = VALUES(file_name),
                    submitted_at = CURRENT_TIMESTAMP'
            );
            $ins->execute([
                $hid,
                $eid,
                $textAnswer !== '' ? $textAnswer : null,
                $filePath,
                $fileName,
            ]);
        } catch (\Throwable) {
            Response::error('Impossible d\'enregistrer la soumission', 503);
        }

        $sub = null;
        try {
            $s = $pdo->prepare(
                'SELECT * FROM teacher_homework_submissions WHERE homework_id = ? AND etudiant_id = ? LIMIT 1'
            );
            $s->execute([$hid, $eid]);
            $sub = $s->fetch() ?: null;
        } catch (\Throwable) {
            $sub = null;
        }

        $submissionCount = 0;
        $totalStudents = 0;
        try {
            $c1 = $pdo->prepare('SELECT COUNT(*) FROM teacher_homework_submissions WHERE homework_id = ?');
            $c1->execute([$hid]);
            $submissionCount = (int) ($c1->fetchColumn() ?: 0);
            $c2 = $pdo->prepare('SELECT COUNT(*) FROM etudiants WHERE groupe_id = ?');
            $c2->execute([(int) ($row['groupe_id'] ?? 0)]);
            $totalStudents = (int) ($c2->fetchColumn() ?: 0);
        } catch (\Throwable) {
            // optional counts
        }

        $payload = $this->mapStudentHomeworkDetailPayload($row, $sub, $submissionCount, $totalStudents);
        Response::success($payload);
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    private function mapStudentHomeworkListRow(array $row): array
    {
        $dueRaw = $row['due_date'] ?? null;
        $dueStr = $dueRaw !== null && $dueRaw !== '' ? (string) $dueRaw : '';
        $submitted = !empty($row['sub_submitted_at']);
        $status = $this->homeworkStudentStatus($dueStr !== '' ? $dueStr : null, $submitted);

        $subAt = null;
        if ($submitted && isset($row['sub_submitted_at'])) {
            $ts = strtotime((string) $row['sub_submitted_at']);

            $subAt = $ts ? date('c', $ts) : (string) $row['sub_submitted_at'];
        }

        $fb = $row['sub_feedback'] ?? null;

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'subject' => (string) ($row['subject_name'] ?? ''),
            'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
            'description' => (string) ($row['description'] ?? ''),
            'due_date' => $dueStr,
            'status' => $status,
            'submitted_at' => $subAt,
            'teacher_feedback' => $fb !== null && $fb !== '' ? (string) $fb : null,
            'attachments' => [],
            'submission_count' => (int) ($row['submission_count'] ?? 0),
            'total_students' => (int) ($row['total_students'] ?? 0),
        ];
    }

    /**
     * @param array<string, mixed>|null $sub
     * @return array<string, mixed>
     */
    private function mapStudentHomeworkDetailPayload(
        array $row,
        ?array $sub,
        int $submissionCount,
        int $totalStudents,
    ): array {
        $dueRaw = $row['due_date'] ?? null;
        $dueStr = $dueRaw !== null && $dueRaw !== '' ? (string) $dueRaw : '';
        $submitted = is_array($sub) && !empty($sub['submitted_at']);
        $status = $this->homeworkStudentStatus($dueStr !== '' ? $dueStr : null, $submitted);

        $subAt = null;
        if ($submitted && isset($sub['submitted_at'])) {
            $ts = strtotime((string) $sub['submitted_at']);
            $subAt = $ts ? date('c', $ts) : (string) $sub['submitted_at'];
        }

        $gradeVal = is_array($sub) ? ($sub['grade'] ?? null) : null;

        return [
            'id' => (int) ($row['id'] ?? 0),
            'title' => (string) ($row['title'] ?? ''),
            'subject' => (string) ($row['subject_name'] ?? ''),
            'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
            'description' => (string) ($row['description'] ?? ''),
            'due_date' => $dueStr,
            'status' => $status,
            'submitted_at' => $subAt,
            'teacher_feedback' => is_array($sub) && isset($sub['teacher_feedback']) && $sub['teacher_feedback'] !== ''
                ? (string) $sub['teacher_feedback'] : null,
            'attachments' => [],
            'submission_count' => $submissionCount,
            'total_students' => $totalStudents,
            'grade' => $gradeVal !== null && $gradeVal !== '' ? round((float) $gradeVal, 2) : null,
            'text_answer' => is_array($sub) ? ($sub['text_answer'] !== null ? (string) $sub['text_answer'] : null) : null,
            'file_path' => is_array($sub) && !empty($sub['file_path']) ? (string) $sub['file_path'] : null,
            'file_name' => is_array($sub) && !empty($sub['file_name']) ? (string) $sub['file_name'] : null,
        ];
    }

    private function homeworkStudentStatus(?string $dueDateYmd, bool $submitted): string
    {
        if ($submitted) {
            return 'submitted';
        }
        if ($dueDateYmd === null || $dueDateYmd === '') {
            return 'pending';
        }
        $dueTs = strtotime($dueDateYmd . ' 00:00:00');
        $todayTs = strtotime(date('Y-m-d') . ' 00:00:00');
        if ($dueTs !== false && $todayTs !== false && $dueTs < $todayTs) {
            return 'overdue';
        }

        return 'pending';
    }

    private function teacherHomeworkTableExists(PDO $pdo): bool
    {
        try {
            $st = $pdo->query("SHOW TABLES LIKE 'teacher_homework'");

            return (bool) $st->fetchColumn();
        } catch (\Throwable) {
            return false;
        }
    }

    private function teacherHomeworkSubmissionsTableExists(PDO $pdo): bool
    {
        try {
            $st = $pdo->query("SHOW TABLES LIKE 'teacher_homework_submissions'");

            return (bool) $st->fetchColumn();
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * Fallback list when submissions migration not applied (no JOIN submissions).
     *
     * @return list<array<string, mixed>>
     */
    private function fetchStudentHomeworkRowsWithoutSubmissionsTable(PDO $pdo, int $gid): array
    {
        $sql = 'SELECT th.id, th.title, th.description, th.due_date,
                       COALESCE(m.nom, g.nom, \'\') AS subject_name,
                       TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                       (SELECT COUNT(*) FROM etudiants e WHERE e.groupe_id = th.groupe_id) AS total_students
                FROM teacher_homework th
                INNER JOIN groupes g ON g.id = th.groupe_id
                LEFT JOIN matieres m ON m.id = g.matiere_id
                INNER JOIN enseignants ens ON ens.id = th.enseignant_id
                INNER JOIN users tu ON tu.id = ens.user_id
                WHERE th.groupe_id = ?
                ORDER BY th.due_date IS NULL, th.due_date ASC, th.id DESC';
        $st = $pdo->prepare($sql);
        $st->execute([$gid]);
        $items = [];
        foreach ($st->fetchAll() as $row) {
            $dueRaw = $row['due_date'] ?? null;
            $dueStr = $dueRaw !== null && $dueRaw !== '' ? (string) $dueRaw : '';
            $status = $this->homeworkStudentStatus($dueStr !== '' ? $dueStr : null, false);
            $items[] = [
                'id' => (int) ($row['id'] ?? 0),
                'title' => (string) ($row['title'] ?? ''),
                'subject' => (string) ($row['subject_name'] ?? ''),
                'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                'description' => (string) ($row['description'] ?? ''),
                'due_date' => $dueStr,
                'status' => $status,
                'submitted_at' => null,
                'teacher_feedback' => null,
                'attachments' => [],
                'submission_count' => 0,
                'total_students' => (int) ($row['total_students'] ?? 0),
                'grade' => null,
            ];
        }

        return $items;
    }

    private function homeworkSubmissionFsPath(?string $webRelative): ?string
    {
        if ($webRelative === null || $webRelative === '') {
            return null;
        }
        $webRelative = ltrim($webRelative, '/');
        if ($webRelative === '' || ! str_starts_with($webRelative, 'storage/')) {
            return null;
        }

        return dirname(__DIR__, 2) . '/' . $webRelative;
    }

    /**
     * POST /api/student/fcm-token — store device token for FCM (upsert by user + platform).
     *
     * @return never
     */
    public function studentFcmToken(Request $request): void
    {
        $body = $request->json();
        $token = trim((string) ($body['token'] ?? ''));
        $platform = strtolower(trim((string) ($body['platform'] ?? 'android')));
        if (!in_array($platform, ['android', 'ios', 'web'], true)) {
            $platform = 'android';
        }
        if ($token === '') {
            Response::error('token requis', 422);
        }
        $userId = (int) ($request->user->sub ?? 0);
        if ($userId < 1) {
            Response::error('Non authentifié', 401);
        }
        $pdo = Database::pdo();
        try {
            $pdo->prepare(
                'INSERT INTO user_fcm_tokens (user_id, token, platform)
                 VALUES (?,?,?)
                 ON DUPLICATE KEY UPDATE token = VALUES(token), updated_at = CURRENT_TIMESTAMP'
            )->execute([$userId, $token, $platform]);
            Response::success(['ok' => true]);
        } catch (\Throwable) {
            Response::error('Impossible d\'enregistrer le jeton', 503);
        }
    }

    public function parentAttendance(Request $request): void
    {
        $childId = (int) ($request->query['childId'] ?? $request->query['child_id'] ?? 0);
        if ($childId <= 0) {
            Response::error('child_id requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertParentAccess($pdo, $request, $childId);
        Response::success($this->attendancePayloadForEtudiant($pdo, $childId));
    }

    public function parentGrades(Request $request): void
    {
        $childId = (int) ($request->query['childId'] ?? $request->query['child_id'] ?? 0);
        if ($childId <= 0) {
            Response::error('child_id requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertParentAccess($pdo, $request, $childId);
        Response::success($this->gradesPayloadForEtudiant($pdo, $childId));
    }

    /**
     * GET /api/student/messages/teachers — teachers of the student's group(s) (compose picker).
     *
     * @return never
     */
    public function studentMessageTeachers(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::success(['items' => []]);

            return;
        }
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        try {
            $st = $pdo->prepare(
                'SELECT DISTINCT ens.id AS teacher_id,
                        tu.prenom, tu.nom,
                        COALESCE(mat.nom, g.nom, \'\') AS teacher_subject
                 FROM etudiants e
                 INNER JOIN groupes g ON g.id = e.groupe_id
                 INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                 INNER JOIN users tu ON tu.id = ens.user_id
                 LEFT JOIN matieres mat ON mat.id = g.matiere_id
                 WHERE e.id = ?'
            );
            $st->execute([$eid]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $prenom = trim((string) ($row['prenom'] ?? ''));
                $nom = trim((string) ($row['nom'] ?? ''));
                $items[] = [
                    'teacher_id' => (int) ($row['teacher_id'] ?? 0),
                    'teacher_name' => trim($prenom . ' ' . $nom),
                    'teacher_initials' => $this->initialsFromName($prenom, $nom),
                    'teacher_subject' => trim((string) ($row['teacher_subject'] ?? '')),
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/student/messages/conversations
     *
     * @return never
     */
    public function studentMessageConversations(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::success([]);

            return;
        }
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        try {
            $sql = 'SELECT tc.id,
                           tc.teacher_id,
                           tu.prenom AS tprenom,
                           tu.nom AS tnom,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                           COALESCE(mat.nom, g.nom, \'\') AS teacher_subject,
                           lm.content AS last_message,
                           lm.sent_at AS last_message_at,
                           (
                             SELECT COUNT(*) FROM teacher_messages tm
                             WHERE tm.conversation_id = tc.id
                               AND tm.sender_role IN (\'teacher\', \'parent\')
                               AND tm.is_read = 0
                           ) AS unread_count
                    FROM teacher_conversations tc
                    INNER JOIN enseignants ens ON ens.id = tc.teacher_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    LEFT JOIN etudiants e ON e.id = tc.participant_id
                    LEFT JOIN groupes g ON g.id = e.groupe_id AND g.enseignant_id = tc.teacher_id
                    LEFT JOIN matieres mat ON mat.id = g.matiere_id
                    LEFT JOIN teacher_messages lm ON lm.id = (
                      SELECT tm2.id FROM teacher_messages tm2
                      WHERE tm2.conversation_id = tc.id
                      ORDER BY tm2.sent_at DESC, tm2.id DESC LIMIT 1
                    )
                    WHERE tc.participant_id = ? AND tc.participant_role = \'student\'
                    ORDER BY COALESCE(lm.sent_at, tc.created_at) DESC, tc.id DESC';
            $st = $pdo->prepare($sql);
            $st->execute([$eid]);
            $out = [];
            foreach ($st->fetchAll() as $row) {
                $initials = $this->initialsFromName(
                    trim((string) ($row['tprenom'] ?? '')),
                    trim((string) ($row['tnom'] ?? ''))
                );
                $sentRaw = $row['last_message_at'] ?? null;
                $ts = $sentRaw !== null && $sentRaw !== '' ? strtotime((string) $sentRaw) : false;
                $out[] = [
                    'id' => (int) ($row['id'] ?? 0),
                    'teacher_id' => (int) ($row['teacher_id'] ?? 0),
                    'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                    'teacher_initials' => $initials,
                    'teacher_subject' => trim((string) ($row['teacher_subject'] ?? '')),
                    'last_message' => $row['last_message'] !== null ? (string) $row['last_message'] : '',
                    'last_message_at' => $ts ? date('c', $ts) : null,
                    'unread_count' => (int) ($row['unread_count'] ?? 0),
                ];
            }
            Response::success($out);
        } catch (\Throwable) {
            Response::success([]);
        }
    }

    /**
     * GET /api/student/messages/{conversationId}
     *
     * @return never
     */
    public function studentMessagesShow(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $cid = (int) ($request->routeParams['conversationId'] ?? 0);
        if ($cid <= 0) {
            Response::error('Conversation invalide', 422);
        }
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $conv = $this->assertStudentOwnsConversation($pdo, $cid, $eid);
        $teacherId = (int) ($conv['teacher_id'] ?? 0);
        try {
            $tc = $pdo->prepare(
                'SELECT tu.prenom, tu.nom,
                        COALESCE(mat.nom, g.nom, \'\') AS teacher_subject
                 FROM enseignants ens
                 INNER JOIN users tu ON tu.id = ens.user_id
                 LEFT JOIN etudiants e ON e.id = ?
                 LEFT JOIN groupes g ON g.id = e.groupe_id AND g.enseignant_id = ens.id
                 LEFT JOIN matieres mat ON mat.id = g.matiere_id
                 WHERE ens.id = ?
                 LIMIT 1'
            );
            $tc->execute([$eid, $teacherId]);
            $meta = $tc->fetch() ?: [];
            $prenom = trim((string) ($meta['prenom'] ?? ''));
            $nom = trim((string) ($meta['nom'] ?? ''));
            $conversationPayload = [
                'id' => $cid,
                'teacher_name' => trim($prenom . ' ' . $nom),
                'teacher_initials' => $this->initialsFromName($prenom, $nom),
                'teacher_subject' => trim((string) ($meta['teacher_subject'] ?? '')),
            ];

            $pdo->prepare(
                'UPDATE teacher_messages SET is_read = 1
                 WHERE conversation_id = ? AND sender_role IN (\'teacher\', \'parent\') AND is_read = 0'
            )->execute([$cid]);

            $ms = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read
                 FROM teacher_messages
                 WHERE conversation_id = ?
                 ORDER BY sent_at ASC, id ASC'
            );
            $ms->execute([$cid]);
            $messages = [];
            foreach ($ms->fetchAll() as $row) {
                $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                    ? strtotime((string) $row['sent_at']) : false;
                $messages[] = [
                    'id' => (int) ($row['id'] ?? 0),
                    'sender_role' => (string) ($row['sender_role'] ?? 'student'),
                    'content' => (string) ($row['content'] ?? ''),
                    'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                    'sent_at' => $sts ? date('c', $sts) : null,
                    'is_read' => (int) ($row['is_read'] ?? 0) === 1,
                ];
            }
            Response::success([
                'conversation' => $conversationPayload,
                'messages' => $messages,
            ]);
        } catch (\Throwable) {
            Response::error('Messagerie indisponible', 503);
        }
    }

    /**
     * POST /api/student/messages/{conversationId}
     *
     * @return never
     */
    public function studentMessageSend(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $cid = (int) ($request->routeParams['conversationId'] ?? 0);
        if ($cid <= 0) {
            Response::error('Conversation invalide', 422);
        }
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $userId = (int) ($request->user->sub ?? 0);
        $this->assertStudentOwnsConversation($pdo, $cid, $eid);

        $content = '';
        $attachmentUrl = null;
        $ct = strtolower((string) ($request->header('Content-Type') ?? ''));
        if (str_contains($ct, 'multipart/form-data')) {
            $content = trim((string) ($_POST['content'] ?? ''));
            $hasFile = isset($_FILES['file']) && is_array($_FILES['file'])
                && !empty($_FILES['file']['tmp_name'])
                && is_uploaded_file((string) $_FILES['file']['tmp_name']);
            if ($hasFile) {
                $tmp = (string) $_FILES['file']['tmp_name'];
                $size = (int) ($_FILES['file']['size'] ?? 0);
                if ($size > 25 * 1024 * 1024) {
                    Response::error('Fichier trop volumineux (max 25 Mo)', 422);
                }
                $orig = (string) ($_FILES['file']['name'] ?? 'upload.bin');
                $safeBase = preg_replace('/[^a-zA-Z0-9._-]/', '_', basename($orig)) ?: 'upload.bin';
                $stored = bin2hex(random_bytes(8)) . '_' . $safeBase;
                $apiRoot = dirname(__DIR__, 2);
                $dir = $apiRoot . '/storage/uploads/teacher_dm';
                if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
                    Response::error('Impossible d\'enregistrer le fichier', 503);
                }
                $full = $dir . '/' . $stored;
                if (!move_uploaded_file($tmp, $full)) {
                    Response::error('Échec du téléversement', 503);
                }
                $attachmentUrl = '/storage/uploads/teacher_dm/' . $stored;
            }
        } else {
            $body = $request->json();
            $content = trim((string) ($body['content'] ?? ''));
        }

        if ($content === '' && ($attachmentUrl === null || $attachmentUrl === '')) {
            Response::error('Message ou fichier requis', 422);
        }

        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_messages (conversation_id, sender_id, sender_role, content, attachment_url, is_read)
                 VALUES (?,?,?,?,?,0)'
            );
            $ins->execute([$cid, $userId, 'student', $content !== '' ? $content : ' ', $attachmentUrl]);
            $mid = (int) $pdo->lastInsertId();
            $rowSt = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read FROM teacher_messages WHERE id = ? LIMIT 1'
            );
            $rowSt->execute([$mid]);
            $row = $rowSt->fetch();
            if (!$row) {
                Response::error('Échec envoi', 500);
            }
            $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                ? strtotime((string) $row['sent_at']) : false;
            $payload = [
                'id' => (int) ($row['id'] ?? 0),
                'sender_role' => (string) ($row['sender_role'] ?? 'student'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishStudentDmWsFromMessageRow($pdo, $cid, $payload, $userId);
            Response::success($payload);
        } catch (\Throwable) {
            Response::error('Échec envoi', 503);
        }
    }

    /**
     * POST /api/student/messages/conversations
     *
     * @return never
     */
    public function studentMessageStartConversation(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $body = $request->json();
        $teacherEnsId = (int) ($body['teacher_id'] ?? 0);
        $first = trim((string) ($body['first_message'] ?? ''));
        if ($teacherEnsId <= 0 || $first === '') {
            Response::error('teacher_id et first_message requis', 422);
        }
        $etu = $this->etudiantFromJwt($pdo, $request);
        $eid = (int) $etu['id'];
        $userId = (int) ($request->user->sub ?? 0);
        if (!$this->teacherTeachesStudentGroup($pdo, $eid, $teacherEnsId)) {
            Response::error('Ce professeur n\'enseigne pas votre groupe', 403);
        }
        try {
            $pdo->beginTransaction();
            $find = $pdo->prepare(
                'SELECT id FROM teacher_conversations
                 WHERE teacher_id = ? AND participant_id = ? AND participant_role = \'student\'
                 LIMIT 1'
            );
            $find->execute([$teacherEnsId, $eid]);
            $existing = $find->fetch();
            if ($existing) {
                $convId = (int) ($existing['id'] ?? 0);
            } else {
                $insC = $pdo->prepare(
                    'INSERT INTO teacher_conversations (teacher_id, participant_id, participant_role)
                     VALUES (?,?,\'student\')'
                );
                $insC->execute([$teacherEnsId, $eid]);
                $convId = (int) $pdo->lastInsertId();
            }
            $insM = $pdo->prepare(
                'INSERT INTO teacher_messages (conversation_id, sender_id, sender_role, content, is_read)
                 VALUES (?,?,?,?,0)'
            );
            $insM->execute([$convId, $userId, 'student', $first]);
            $mid = (int) $pdo->lastInsertId();
            $pdo->commit();

            $rowSt = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read FROM teacher_messages WHERE id = ? LIMIT 1'
            );
            $rowSt->execute([$mid]);
            $row = $rowSt->fetch();
            if (!$row) {
                Response::error('Échec création', 500);
            }
            $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                ? strtotime((string) $row['sent_at']) : false;
            $msgPayload = [
                'id' => (int) ($row['id'] ?? 0),
                'sender_role' => (string) ($row['sender_role'] ?? 'student'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishStudentDmWsFromMessageRow($pdo, $convId, $msgPayload, $userId);
            Response::success([
                'conversation_id' => $convId,
                'message' => $msgPayload,
            ]);
        } catch (\Throwable) {
            try {
                $pdo->rollBack();
            } catch (\Throwable) {
                // ignore
            }
            Response::error('Échec création conversation', 503);
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function assertStudentOwnsConversation(PDO $pdo, int $conversationId, int $etudiantId): array
    {
        $st = $pdo->prepare(
            'SELECT * FROM teacher_conversations WHERE id = ? AND participant_id = ? AND participant_role = \'student\' LIMIT 1'
        );
        $st->execute([$conversationId, $etudiantId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Conversation introuvable', 404);
        }

        return $row;
    }

    private function teacherTeachesStudentGroup(PDO $pdo, int $etudiantId, int $enseignantId): bool
    {
        try {
            $st = $pdo->prepare(
                'SELECT 1 FROM groupes g
                 INNER JOIN etudiants e ON e.groupe_id = g.id
                 WHERE e.id = ? AND g.enseignant_id = ?
                 LIMIT 1'
            );
            $st->execute([$etudiantId, $enseignantId]);

            return (bool) $st->fetch();
        } catch (\Throwable) {
            return false;
        }
    }

    private function teacherDmTablesExist(PDO $pdo): bool
    {
        try {
            $pdo->query('SELECT 1 FROM teacher_conversations LIMIT 1');

            return true;
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * @param array<string, mixed> $restPayload id, sender_role, content, attachment_url?, sent_at, is_read
     */
    private function publishStudentDmWsFromMessageRow(
        PDO $pdo,
        int $conversationId,
        array $restPayload,
        int $senderUserId
    ): void {
        $streamKey = $this->dmStreamKey($conversationId);
        $name = '';
        try {
            $u = $pdo->prepare('SELECT prenom, nom FROM users WHERE id = ? LIMIT 1');
            $u->execute([$senderUserId]);
            $ur = $u->fetch();
            if ($ur) {
                $name = trim((string) (($ur['prenom'] ?? '') . ' ' . ($ur['nom'] ?? '')));
            }
        } catch (\Throwable) {
            $name = '';
        }
        $text = (string) ($restPayload['content'] ?? '');
        $attach = $restPayload['attachment_url'] ?? null;
        if ($attach !== null && $attach !== '') {
            $text = trim($text);
            if ($text !== '') {
                $text .= "\n" . (string) $attach;
            } else {
                $text = (string) $attach;
            }
        }
        $sentAtStr = (string) ($restPayload['sent_at'] ?? '');
        $ts = $sentAtStr !== '' ? strtotime($sentAtStr) : time();
        LiveChatRedisPublisher::publishChatMessage($streamKey, [
            'id' => (string) ($restPayload['id'] ?? ''),
            'user_id' => $senderUserId,
            'username' => $name !== '' ? $name : ('User ' . $senderUserId),
            'avatar' => '',
            'message' => $text,
            'timestamp' => $ts,
            'role' => (string) ($restPayload['sender_role'] ?? 'student'),
            'db_id' => (int) ($restPayload['id'] ?? 0),
            'sender_role' => (string) ($restPayload['sender_role'] ?? 'student'),
        ]);
    }

    private function dmStreamKey(int $conversationId): string
    {
        return 'conv_' . $conversationId;
    }

    /**
     * @return array<string, mixed>
     */
    private function etudiantFromJwt(PDO $pdo, Request $request): array
    {
        $userId = (int) ($request->user->sub ?? 0);
        $st = $pdo->prepare('SELECT * FROM etudiants WHERE user_id = ? LIMIT 1');
        $st->execute([$userId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Profil étudiant introuvable', 404);
        }

        return $row;
    }

    private function initialsFromName(string $prenom, string $nom): string
    {
        $a = mb_strtoupper(mb_substr(trim($prenom), 0, 1));
        $b = mb_strtoupper(mb_substr(trim($nom), 0, 1));
        if ($a === '' && $b === '') {
            return '?';
        }
        if ($b === '') {
            return $a;
        }
        if ($a === '') {
            return $b;
        }

        return $a . $b;
    }

    /** @param mixed $rawDatetime mysql datetime string or null */
    private function formatNextSession(mixed $rawDatetime): string
    {
        if ($rawDatetime === null || $rawDatetime === '') {
            return '';
        }
        $ts = strtotime((string) $rawDatetime);

        return $ts ? date('Y-m-d H:i', $ts) : '';
    }

    private function assertParentAccess(PDO $pdo, Request $request, int $etudiantId): void
    {
        $parentId = (int) ($request->user->sub ?? 0);
        if ($parentId < 1 || !$this->parentHasLinkedChild($pdo, $parentId, $etudiantId)) {
            Response::error('Accès refusé', 403);
        }
    }

    /** True if parent_user_id is linked to etudiant_id via legacy or parent_children table. */
    private function parentHasLinkedChild(PDO $pdo, int $parentUserId, int $etudiantId): bool
    {
        try {
            $st = $pdo->prepare(
                'SELECT 1 FROM parent_etudiant_links WHERE parent_user_id = ? AND etudiant_id = ? LIMIT 1'
            );
            $st->execute([$parentUserId, $etudiantId]);
            if ($st->fetch()) {
                return true;
            }
        } catch (\Throwable) {
            // optional table
        }
        try {
            $st = $pdo->prepare(
                'SELECT 1 FROM parent_children WHERE parent_user_id = ? AND etudiant_id = ? LIMIT 1'
            );
            $st->execute([$parentUserId, $etudiantId]);
            if ($st->fetch()) {
                return true;
            }
        } catch (\Throwable) {
            // migration not applied
        }

        return false;
    }

    /**
     * @return list<int>
     */
    private function parentLinkedEtudiantIds(PDO $pdo, int $parentUserId): array
    {
        $ids = [];
        try {
            $st = $pdo->prepare('SELECT etudiant_id FROM parent_etudiant_links WHERE parent_user_id = ?');
            $st->execute([$parentUserId]);
            foreach ($st->fetchAll() as $r) {
                $ids[] = (int) ($r['etudiant_id'] ?? 0);
            }
        } catch (\Throwable) {
            // ignore
        }
        try {
            $st = $pdo->prepare('SELECT etudiant_id FROM parent_children WHERE parent_user_id = ?');
            $st->execute([$parentUserId]);
            foreach ($st->fetchAll() as $r) {
                $ids[] = (int) ($r['etudiant_id'] ?? 0);
            }
        } catch (\Throwable) {
            // ignore
        }

        return array_values(array_unique(array_filter($ids, static fn (int $x): bool => $x > 0)));
    }

    /**
     * GET /api/parent/dashboard
     *
     * @return never
     */
    public function parentDashboard(Request $request): void
    {
        $pdo = Database::pdo();
        $parentUserId = (int) ($request->user->sub ?? 0);
        if ($parentUserId < 1) {
            Response::error('Non authentifié', 401);
        }

        $parentPayload = [
            'name' => '',
            'avatar_initials' => '?',
        ];
        try {
            $pu = $pdo->prepare('SELECT prenom, nom FROM users WHERE id = ? LIMIT 1');
            $pu->execute([$parentUserId]);
            $ur = $pu->fetch();
            if ($ur) {
                $pr = trim((string) ($ur['prenom'] ?? ''));
                $nm = trim((string) ($ur['nom'] ?? ''));
                $parentPayload['name'] = trim($pr . ' ' . $nm);
                $parentPayload['avatar_initials'] = $this->initialsFromName($pr, $nm);
            }
        } catch (\Throwable) {
            // keep defaults
        }

        $childIds = $this->parentLinkedEtudiantIds($pdo, $parentUserId);
        $childrenOut = [];

        foreach ($childIds as $eid) {
            $childrenOut[] = $this->parentDashboardChildCard($pdo, $eid);
        }

        Response::success([
            'parent' => $parentPayload,
            'children' => $childrenOut,
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function parentDashboardChildCard(PDO $pdo, int $eid): array
    {
        $name = '';
        $initials = '?';
        $groupName = '';
        $subject = '';
        $gid = 0;
        try {
            $st = $pdo->prepare(
                'SELECT e.id, e.groupe_id, u.prenom, u.nom, g.nom AS groupe_nom,
                        COALESCE(m.nom, g.nom, \'\') AS subject_name
                 FROM etudiants e
                 INNER JOIN users u ON u.id = e.user_id
                 LEFT JOIN groupes g ON g.id = e.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 WHERE e.id = ?
                 LIMIT 1'
            );
            $st->execute([$eid]);
            $row = $st->fetch();
            if ($row) {
                $gid = (int) ($row['groupe_id'] ?? 0);
                $pr = trim((string) ($row['prenom'] ?? ''));
                $nm = trim((string) ($row['nom'] ?? ''));
                $name = trim($pr . ' ' . $nm);
                $initials = $this->initialsFromName($pr, $nm);
                $groupName = (string) ($row['groupe_nom'] ?? '');
                $subject = (string) ($row['subject_name'] ?? '');
            }
        } catch (\Throwable) {
            // defaults
        }

        $attendancePct = null;
        $avgGrade = null;
        $pendingHw = 0;
        $hwCompletionPct = null;
        $hasLiveNow = false;

        try {
            $st = $pdo->prepare(
                'SELECT ROUND(
                    SUM(CASE WHEN status = \'present\' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0), 1
                ) FROM teacher_attendance_marks WHERE etudiant_id = ?'
            );
            $st->execute([$eid]);
            $pct = $st->fetchColumn();
            if ($pct !== null && $pct !== false && $pct !== '') {
                $attendancePct = round((float) $pct, 1);
            }
        } catch (\Throwable) {
        }

        try {
            $st = $pdo->prepare(
                'SELECT ROUND(AVG((score / NULLIF(max_score, 0)) * 20), 2)
                 FROM teacher_grade_entries WHERE etudiant_id = ?'
            );
            $st->execute([$eid]);
            $avg = $st->fetchColumn();
            if ($avg !== null && $avg !== false && $avg !== '') {
                $avgGrade = round((float) $avg, 2);
            }
        } catch (\Throwable) {
        }

        if ($gid > 0) {
            try {
                $ln = $pdo->prepare(
                    "SELECT 1 FROM teacher_live_sessions
                     WHERE groupe_id = ? AND status = 'live' LIMIT 1"
                );
                $ln->execute([$gid]);
                $hasLiveNow = (bool) $ln->fetch();
            } catch (\Throwable) {
            }
        }

        if ($gid > 0 && $this->teacherHomeworkSubmissionsTableExists($pdo)) {
            try {
                $st = $pdo->prepare(
                    'SELECT COUNT(*) FROM teacher_homework th
                     LEFT JOIN teacher_homework_submissions hs
                       ON hs.homework_id = th.id AND hs.etudiant_id = ?
                     WHERE th.groupe_id = ?
                       AND hs.id IS NULL
                       AND (th.due_date IS NULL OR th.due_date >= CURDATE())'
                );
                $st->execute([$eid, $gid]);
                $pendingHw = (int) ($st->fetchColumn() ?: 0);
            } catch (\Throwable) {
            }

            try {
                $st = $pdo->prepare('SELECT COUNT(*) FROM teacher_homework WHERE groupe_id = ?');
                $st->execute([$gid]);
                $hwTotal = (int) ($st->fetchColumn() ?: 0);
                if ($hwTotal === 0) {
                    $hwCompletionPct = 100.0;
                } else {
                    $doneSt = $pdo->prepare(
                        'SELECT COUNT(*) FROM teacher_homework_submissions WHERE etudiant_id = ?'
                    );
                    $doneSt->execute([$eid]);
                    $done = (int) ($doneSt->fetchColumn() ?: 0);
                    $hwCompletionPct = (float) min(100, max(0, (int) round($done * 100 / $hwTotal)));
                }
            } catch (\Throwable) {
            }
        }

        $recentGrades = [];
        try {
            $rg = $pdo->prepare(
                'SELECT ge.subject_label, ge.score, ge.max_score, ge.created_at
                 FROM teacher_grade_entries ge
                 WHERE ge.etudiant_id = ?
                 ORDER BY ge.created_at DESC
                 LIMIT 3'
            );
            $rg->execute([$eid]);
            foreach ($rg->fetchAll() as $gr) {
                $sub = trim((string) ($gr['subject_label'] ?? ''));
                $recentGrades[] = [
                    'subject' => $sub !== '' ? $sub : '—',
                    'grade' => round((float) ($gr['score'] ?? 0), 2),
                    'date' => $this->gradeEntryDateYmd($gr['created_at'] ?? null),
                ];
            }
        } catch (\Throwable) {
        }

        $upcomingClasses = [];
        if ($gid > 0) {
            try {
                $uc = $pdo->prepare(
                    'SELECT tls.starts_at,
                            COALESCE(mat.nom, g.nom, \'\') AS subject_name,
                            TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                     FROM teacher_live_sessions tls
                     INNER JOIN groupes g ON g.id = tls.groupe_id
                     LEFT JOIN matieres mat ON mat.id = g.matiere_id
                     INNER JOIN enseignants ens ON ens.id = tls.enseignant_id
                     INNER JOIN users tu ON tu.id = ens.user_id
                     WHERE tls.groupe_id = ?
                       AND tls.starts_at >= NOW()
                       AND tls.status <> \'ended\'
                     ORDER BY tls.starts_at ASC
                     LIMIT 2'
                );
                $uc->execute([$gid]);
                foreach ($uc->fetchAll() as $ur) {
                    $raw = (string) ($ur['starts_at'] ?? '');
                    $ts = strtotime($raw);
                    $upcomingClasses[] = [
                        'subject' => (string) ($ur['subject_name'] ?? ''),
                        'time' => $ts ? date('Y-m-d H:i', $ts) : $raw,
                        'teacher_name' => trim((string) ($ur['teacher_name'] ?? '')),
                    ];
                }
            } catch (\Throwable) {
            }
        }

        return [
            'id' => $eid,
            'name' => $name,
            'initials' => $initials,
            'group_name' => $groupName,
            'subject' => $subject,
            'attendance_pct' => $attendancePct,
            'avg_grade' => $avgGrade,
            'homework_completion_pct' => $hwCompletionPct,
            'pending_homework_count' => $pendingHw,
            'has_live_now' => $hasLiveNow,
            'recent_grades' => $recentGrades,
            'upcoming_classes' => $upcomingClasses,
        ];
    }

    /**
     * GET /api/parent/children
     *
     * @return never
     */
    public function parentChildren(Request $request): void
    {
        $pdo = Database::pdo();
        $parentUserId = (int) ($request->user->sub ?? 0);
        if ($parentUserId < 1) {
            Response::error('Non authentifié', 401);
        }
        $ids = $this->parentLinkedEtudiantIds($pdo, $parentUserId);
        $items = [];
        foreach ($ids as $eid) {
            try {
                $st = $pdo->prepare(
                    'SELECT e.id, u.prenom, u.nom, g.nom AS groupe_nom,
                            COALESCE(m.nom, g.nom, \'\') AS subject_name
                     FROM etudiants e
                     INNER JOIN users u ON u.id = e.user_id
                     LEFT JOIN groupes g ON g.id = e.groupe_id
                     LEFT JOIN matieres m ON m.id = g.matiere_id
                     WHERE e.id = ?
                     LIMIT 1'
                );
                $st->execute([$eid]);
                $row = $st->fetch();
                if (!$row) {
                    continue;
                }
                $pr = trim((string) ($row['prenom'] ?? ''));
                $nm = trim((string) ($row['nom'] ?? ''));
                $items[] = [
                    'id' => $eid,
                    'name' => trim($pr . ' ' . $nm),
                    'initials' => $this->initialsFromName($pr, $nm),
                    'group_name' => (string) ($row['groupe_nom'] ?? ''),
                    'subject' => (string) ($row['subject_name'] ?? ''),
                ];
            } catch (\Throwable) {
            }
        }
        Response::success(['items' => $items]);
    }

    /**
     * GET /api/parent/lessons?child_id=
     *
     * @return never
     */
    public function parentLessons(Request $request): void
    {
        $childId = (int) ($request->query['childId'] ?? $request->query['child_id'] ?? 0);
        if ($childId <= 0) {
            Response::error('child_id requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertParentAccess($pdo, $request, $childId);
        $st = $pdo->prepare('SELECT groupe_id FROM etudiants WHERE id = ? LIMIT 1');
        $st->execute([$childId]);
        $gid = (int) ($st->fetchColumn() ?: 0);
        if ($gid <= 0) {
            Response::success(['items' => []]);

            return;
        }

        $threshold = time() - 48 * 3600;
        try {
            $sql = 'SELECT tl.id, tl.title, tl.lesson_date, tl.created_at, tl.file_path, tl.mime_type,
                           tl.groupe_id,
                           g.matiere_id AS groupe_matiere_id,
                           g.nom AS group_name,
                           COALESCE(m.nom, g.nom) AS subject_name,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                    FROM teacher_lessons tl
                    INNER JOIN groupes g ON g.id = tl.groupe_id
                    LEFT JOIN matieres m ON m.id = g.matiere_id
                    INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    WHERE tl.groupe_id = ?
                    ORDER BY tl.lesson_date DESC, tl.id DESC';

            $st = $pdo->prepare($sql);
            $st->execute([$gid]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $counts = $this->lessonAttachmentCounts(
                    (string) ($row['file_path'] ?? ''),
                    (string) ($row['mime_type'] ?? '')
                );
                $gidRow = (int) ($row['groupe_id'] ?? 0);
                $matiereId = (int) ($row['groupe_matiere_id'] ?? 0);
                $colorIndex = $matiereId > 0 ? ($matiereId % 4) : ($gidRow % 4);
                $createdTs = strtotime((string) ($row['created_at'] ?? ''));
                $items[] = [
                    'id' => (int) $row['id'],
                    'group_id' => $gidRow,
                    'title' => (string) ($row['title'] ?? ''),
                    'subject' => (string) ($row['subject_name'] ?? ''),
                    'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                    'date' => $this->lessonDateYmd($row['lesson_date'] ?? null),
                    'is_new' => ($createdTs && $createdTs >= $threshold),
                    'pdf_count' => $counts['pdf'],
                    'video_count' => $counts['video'],
                    'file_count' => $counts['file'],
                    'group_name' => (string) ($row['group_name'] ?? ''),
                    'color_index' => $colorIndex,
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/parent/homework?child_id=
     *
     * @return never
     */
    public function parentHomework(Request $request): void
    {
        $childId = (int) ($request->query['childId'] ?? $request->query['child_id'] ?? 0);
        if ($childId <= 0) {
            Response::error('child_id requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertParentAccess($pdo, $request, $childId);
        $st = $pdo->prepare('SELECT groupe_id FROM etudiants WHERE id = ? LIMIT 1');
        $st->execute([$childId]);
        $gid = (int) ($st->fetchColumn() ?: 0);
        if ($gid <= 0) {
            Response::success(['items' => []]);

            return;
        }

        if (!$this->teacherHomeworkSubmissionsTableExists($pdo)) {
            if (!$this->teacherHomeworkTableExists($pdo)) {
                Response::success(['items' => []]);

                return;
            }
            try {
                $items = $this->fetchStudentHomeworkRowsWithoutSubmissionsTable($pdo, $gid);
                Response::success(['items' => $items]);
            } catch (\Throwable) {
                Response::success(['items' => []]);
            }

            return;
        }

        try {
            $sql = 'SELECT th.id, th.title, th.description, th.due_date,
                           COALESCE(m.nom, g.nom, \'\') AS subject_name,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                           hs.submitted_at AS sub_submitted_at,
                           hs.teacher_feedback AS sub_feedback,
                           (SELECT COUNT(*) FROM teacher_homework_submissions s2 WHERE s2.homework_id = th.id) AS submission_count,
                           (SELECT COUNT(*) FROM etudiants e WHERE e.groupe_id = th.groupe_id) AS total_students
                    FROM teacher_homework th
                    INNER JOIN groupes g ON g.id = th.groupe_id
                    LEFT JOIN matieres m ON m.id = g.matiere_id
                    INNER JOIN enseignants ens ON ens.id = th.enseignant_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    LEFT JOIN teacher_homework_submissions hs
                      ON hs.homework_id = th.id AND hs.etudiant_id = ?
                    WHERE th.groupe_id = ?
                    ORDER BY th.due_date IS NULL, th.due_date ASC, th.id DESC';

            $st = $pdo->prepare($sql);
            $st->execute([$childId, $gid]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $items[] = $this->mapStudentHomeworkListRow($row);
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/parent/messages/teachers
     *
     * @return never
     */
    public function parentMessageTeachers(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::success(['items' => []]);

            return;
        }
        $parentUserId = (int) ($request->user->sub ?? 0);
        $ids = $this->parentLinkedEtudiantIds($pdo, $parentUserId);
        if ($ids === []) {
            Response::success(['items' => []]);

            return;
        }
        $placeholders = implode(',', array_fill(0, count($ids), '?'));
        try {
            $sql = "SELECT DISTINCT ens.id AS teacher_id,
                           tu.prenom, tu.nom,
                           COALESCE(mat.nom, g.nom, '') AS teacher_subject
                    FROM etudiants e
                    INNER JOIN groupes g ON g.id = e.groupe_id
                    INNER JOIN enseignants ens ON ens.id = g.enseignant_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    LEFT JOIN matieres mat ON mat.id = g.matiere_id
                    WHERE e.id IN ($placeholders)";
            $st = $pdo->prepare($sql);
            $st->execute($ids);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $prenom = trim((string) ($row['prenom'] ?? ''));
                $nom = trim((string) ($row['nom'] ?? ''));
                $items[] = [
                    'teacher_id' => (int) ($row['teacher_id'] ?? 0),
                    'teacher_name' => trim($prenom . ' ' . $nom),
                    'teacher_initials' => $this->initialsFromName($prenom, $nom),
                    'teacher_subject' => trim((string) ($row['teacher_subject'] ?? '')),
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * GET /api/parent/messages/conversations
     *
     * @return never
     */
    public function parentMessageConversations(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::success([]);

            return;
        }
        $parentUserId = (int) ($request->user->sub ?? 0);
        try {
            $sql = 'SELECT tc.id,
                           tc.teacher_id,
                           tu.prenom AS tprenom,
                           tu.nom AS tnom,
                           TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name,
                           COALESCE(
                             (SELECT COALESCE(mat.nom, g.nom, \'\') FROM groupes g
                              LEFT JOIN matieres mat ON mat.id = g.matiere_id
                              WHERE g.enseignant_id = tc.teacher_id
                              ORDER BY g.id ASC LIMIT 1),
                             \'\'
                           ) AS teacher_subject,
                           lm.content AS last_message,
                           lm.sent_at AS last_message_at,
                           (
                             SELECT COUNT(*) FROM teacher_messages tm
                             WHERE tm.conversation_id = tc.id
                               AND tm.sender_role = \'teacher\'
                               AND tm.is_read = 0
                           ) AS unread_count
                    FROM teacher_conversations tc
                    INNER JOIN enseignants ens ON ens.id = tc.teacher_id
                    INNER JOIN users tu ON tu.id = ens.user_id
                    LEFT JOIN teacher_messages lm ON lm.id = (
                      SELECT tm2.id FROM teacher_messages tm2
                      WHERE tm2.conversation_id = tc.id
                      ORDER BY tm2.sent_at DESC, tm2.id DESC LIMIT 1
                    )
                    WHERE tc.participant_id = ? AND tc.participant_role = \'parent\'
                    ORDER BY COALESCE(lm.sent_at, tc.created_at) DESC, tc.id DESC';
            $st = $pdo->prepare($sql);
            $st->execute([$parentUserId]);
            $out = [];
            foreach ($st->fetchAll() as $row) {
                $initials = $this->initialsFromName(
                    trim((string) ($row['tprenom'] ?? '')),
                    trim((string) ($row['tnom'] ?? ''))
                );
                $sentRaw = $row['last_message_at'] ?? null;
                $ts = $sentRaw !== null && $sentRaw !== '' ? strtotime((string) $sentRaw) : false;
                $out[] = [
                    'id' => (int) ($row['id'] ?? 0),
                    'teacher_id' => (int) ($row['teacher_id'] ?? 0),
                    'teacher_name' => trim((string) ($row['teacher_name'] ?? '')),
                    'teacher_initials' => $initials,
                    'teacher_subject' => trim((string) ($row['teacher_subject'] ?? '')),
                    'last_message' => $row['last_message'] !== null ? (string) $row['last_message'] : '',
                    'last_message_at' => $ts ? date('c', $ts) : null,
                    'unread_count' => (int) ($row['unread_count'] ?? 0),
                ];
            }
            Response::success($out);
        } catch (\Throwable) {
            Response::success([]);
        }
    }

    /**
     * GET /api/parent/messages/{conversationId}
     *
     * @return never
     */
    public function parentMessagesShow(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $cid = (int) ($request->routeParams['conversationId'] ?? 0);
        if ($cid <= 0) {
            Response::error('Conversation invalide', 422);
        }
        $parentUserId = (int) ($request->user->sub ?? 0);
        $conv = $this->assertParentOwnsConversation($pdo, $cid, $parentUserId);
        $teacherEnsId = (int) ($conv['teacher_id'] ?? 0);

        try {
            $tc = $pdo->prepare(
                'SELECT tu.prenom, tu.nom,
                        COALESCE(
                          (SELECT COALESCE(mat.nom, g.nom, \'\') FROM groupes g
                           LEFT JOIN matieres mat ON mat.id = g.matiere_id
                           WHERE g.enseignant_id = ?
                           ORDER BY g.id ASC LIMIT 1),
                          \'\'
                        ) AS teacher_subject
                 FROM enseignants ens
                 INNER JOIN users tu ON tu.id = ens.user_id
                 WHERE ens.id = ?
                 LIMIT 1'
            );
            $tc->execute([$teacherEnsId, $teacherEnsId]);
            $meta = $tc->fetch() ?: [];
            $prenom = trim((string) ($meta['prenom'] ?? ''));
            $nom = trim((string) ($meta['nom'] ?? ''));
            $conversationPayload = [
                'id' => $cid,
                'teacher_name' => trim($prenom . ' ' . $nom),
                'teacher_initials' => $this->initialsFromName($prenom, $nom),
                'teacher_subject' => trim((string) ($meta['teacher_subject'] ?? '')),
            ];

            $pdo->prepare(
                'UPDATE teacher_messages SET is_read = 1
                 WHERE conversation_id = ? AND sender_role = \'teacher\' AND is_read = 0'
            )->execute([$cid]);

            $ms = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read
                 FROM teacher_messages
                 WHERE conversation_id = ?
                 ORDER BY sent_at ASC, id ASC'
            );
            $ms->execute([$cid]);
            $messages = [];
            foreach ($ms->fetchAll() as $row) {
                $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                    ? strtotime((string) $row['sent_at']) : false;
                $messages[] = [
                    'id' => (int) ($row['id'] ?? 0),
                    'sender_role' => (string) ($row['sender_role'] ?? 'parent'),
                    'content' => (string) ($row['content'] ?? ''),
                    'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                    'sent_at' => $sts ? date('c', $sts) : null,
                    'is_read' => (int) ($row['is_read'] ?? 0) === 1,
                ];
            }
            Response::success([
                'conversation' => $conversationPayload,
                'messages' => $messages,
            ]);
        } catch (\Throwable) {
            Response::error('Messagerie indisponible', 503);
        }
    }

    /**
     * POST /api/parent/messages/{conversationId}
     *
     * @return never
     */
    public function parentMessageSend(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $cid = (int) ($request->routeParams['conversationId'] ?? 0);
        if ($cid <= 0) {
            Response::error('Conversation invalide', 422);
        }
        $parentUserId = (int) ($request->user->sub ?? 0);
        $this->assertParentOwnsConversation($pdo, $cid, $parentUserId);

        $content = '';
        $attachmentUrl = null;
        $ct = strtolower((string) ($request->header('Content-Type') ?? ''));
        if (str_contains($ct, 'multipart/form-data')) {
            $content = trim((string) ($_POST['content'] ?? ''));
            $hasFile = isset($_FILES['file']) && is_array($_FILES['file'])
                && !empty($_FILES['file']['tmp_name'])
                && is_uploaded_file((string) $_FILES['file']['tmp_name']);
            if ($hasFile) {
                $tmp = (string) $_FILES['file']['tmp_name'];
                $size = (int) ($_FILES['file']['size'] ?? 0);
                if ($size > 25 * 1024 * 1024) {
                    Response::error('Fichier trop volumineux (max 25 Mo)', 422);
                }
                $orig = (string) ($_FILES['file']['name'] ?? 'upload.bin');
                $safeBase = preg_replace('/[^a-zA-Z0-9._-]/', '_', basename($orig)) ?: 'upload.bin';
                $stored = bin2hex(random_bytes(8)) . '_' . $safeBase;
                $apiRoot = dirname(__DIR__, 2);
                $dir = $apiRoot . '/storage/uploads/teacher_dm';
                if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
                    Response::error('Impossible d\'enregistrer le fichier', 503);
                }
                $full = $dir . '/' . $stored;
                if (!move_uploaded_file($tmp, $full)) {
                    Response::error('Échec du téléversement', 503);
                }
                $attachmentUrl = '/storage/uploads/teacher_dm/' . $stored;
            }
        } else {
            $body = $request->json();
            $content = trim((string) ($body['content'] ?? ''));
        }

        if ($content === '' && ($attachmentUrl === null || $attachmentUrl === '')) {
            Response::error('Message ou fichier requis', 422);
        }

        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_messages (conversation_id, sender_id, sender_role, content, attachment_url, is_read)
                 VALUES (?,?,?,?,?,0)'
            );
            $ins->execute([$cid, $parentUserId, 'parent', $content !== '' ? $content : ' ', $attachmentUrl]);
            $mid = (int) $pdo->lastInsertId();
            $rowSt = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read FROM teacher_messages WHERE id = ? LIMIT 1'
            );
            $rowSt->execute([$mid]);
            $row = $rowSt->fetch();
            if (!$row) {
                Response::error('Échec envoi', 500);
            }
            $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                ? strtotime((string) $row['sent_at']) : false;
            $payload = [
                'id' => (int) ($row['id'] ?? 0),
                'sender_role' => (string) ($row['sender_role'] ?? 'parent'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishStudentDmWsFromMessageRow($pdo, $cid, $payload, $parentUserId);
            Response::success($payload);
        } catch (\Throwable) {
            Response::error('Échec envoi', 503);
        }
    }

    /**
     * POST /api/parent/messages/conversations
     *
     * @return never
     */
    public function parentMessageStartConversation(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $body = $request->json();
        $teacherEnsId = (int) ($body['teacher_id'] ?? 0);
        $first = trim((string) ($body['first_message'] ?? ''));
        if ($teacherEnsId <= 0 || $first === '') {
            Response::error('teacher_id et first_message requis', 422);
        }
        $parentUserId = (int) ($request->user->sub ?? 0);
        if (!$this->parentTeacherTeachesAnyLinkedChild($pdo, $parentUserId, $teacherEnsId)) {
            Response::error('Ce professeur n\'enseigne pas vos enfants', 403);
        }
        try {
            $pdo->beginTransaction();
            $find = $pdo->prepare(
                'SELECT id FROM teacher_conversations
                 WHERE teacher_id = ? AND participant_id = ? AND participant_role = \'parent\' LIMIT 1'
            );
            $find->execute([$teacherEnsId, $parentUserId]);
            $existing = $find->fetch();
            if ($existing) {
                $convId = (int) ($existing['id'] ?? 0);
            } else {
                $insC = $pdo->prepare(
                    'INSERT INTO teacher_conversations (teacher_id, participant_id, participant_role)
                     VALUES (?,?,\'parent\')'
                );
                $insC->execute([$teacherEnsId, $parentUserId]);
                $convId = (int) $pdo->lastInsertId();
            }
            $insM = $pdo->prepare(
                'INSERT INTO teacher_messages (conversation_id, sender_id, sender_role, content, is_read)
                 VALUES (?,?,?,?,0)'
            );
            $insM->execute([$convId, $parentUserId, 'parent', $first]);
            $mid = (int) $pdo->lastInsertId();
            $pdo->commit();

            $rowSt = $pdo->prepare(
                'SELECT id, sender_role, content, attachment_url, sent_at, is_read FROM teacher_messages WHERE id = ? LIMIT 1'
            );
            $rowSt->execute([$mid]);
            $row = $rowSt->fetch();
            if (!$row) {
                Response::error('Échec création', 500);
            }
            $sts = $row['sent_at'] !== null && $row['sent_at'] !== ''
                ? strtotime((string) $row['sent_at']) : false;
            $msgPayload = [
                'id' => (int) ($row['id'] ?? 0),
                'sender_role' => (string) ($row['sender_role'] ?? 'parent'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishStudentDmWsFromMessageRow($pdo, $convId, $msgPayload, $parentUserId);
            Response::success([
                'conversation_id' => $convId,
                'message' => $msgPayload,
            ]);
        } catch (\Throwable) {
            try {
                $pdo->rollBack();
            } catch (\Throwable) {
                // ignore
            }
            Response::error('Échec création conversation', 503);
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function assertParentOwnsConversation(PDO $pdo, int $conversationId, int $parentUserId): array
    {
        $st = $pdo->prepare(
            'SELECT * FROM teacher_conversations WHERE id = ? AND participant_id = ? AND participant_role = \'parent\' LIMIT 1'
        );
        $st->execute([$conversationId, $parentUserId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Conversation introuvable', 404);
        }

        return $row;
    }

    private function parentTeacherTeachesAnyLinkedChild(PDO $pdo, int $parentUserId, int $enseignantId): bool
    {
        $ids = $this->parentLinkedEtudiantIds($pdo, $parentUserId);
        foreach ($ids as $eid) {
            if ($this->teacherTeachesStudentGroup($pdo, $eid, $enseignantId)) {
                return true;
            }
        }

        return false;
    }

    /** Issue Agora subscriber RTC token for a scheduled/live teacher session. */
    public function studentLiveJoin(Request $request): void
    {
        $body = $request->json();
        $sid = (int) ($body['session_id'] ?? 0);
        if ($sid <= 0) {
            Response::error('session_id requis', 422);
        }
        $pdo = Database::pdo();
        $etu = $this->etudiantFromJwt($pdo, $request);
        try {
            $st = $pdo->prepare('SELECT * FROM teacher_live_sessions WHERE id = ? LIMIT 1');
            $st->execute([$sid]);
            $row = $st->fetch();
            if (!$row) {
                Response::error('Séance introuvable', 404);
            }
            if ((int) $row['groupe_id'] !== (int) ($etu['groupe_id'] ?? 0)) {
                Response::error('Accès refusé', 403);
            }
        } catch (\Throwable) {
            Response::error('Live indisponible', 503);
        }

        $channel = (string) $row['agora_channel'];
        $jwtUid = (int) ($request->user->sub ?? 0);
        $uidRtc = $this->agoraUidFromJwtSub($jwtUid);
        require_once dirname(__DIR__, 2) . '/third_party/agora/RtcTokenBuilder2.php';
        $token = $this->buildAgoraToken($channel, $uidRtc, \RtcTokenBuilder2::ROLE_SUBSCRIBER);
        $appId = trim((string) ($_ENV['AGORA_APP_ID'] ?? ''));

        if ($appId === '' || $token === '') {
            Response::error('Agora non configuré', 503);
        }

        try {
            if ($this->teacherLiveSessionsHasStudentCountColumn($pdo)) {
                $pdo->prepare(
                    'UPDATE teacher_live_sessions SET student_count = student_count + 1 WHERE id = ?'
                )->execute([(int) $row['id']]);
            }
        } catch (\Throwable) {
            // non-fatal if counter missing or race
        }

        $subjectLabel = '';
        $teacherName = '';
        try {
            $meta = $pdo->prepare(
                'SELECT COALESCE(m.nom, g.nom, \'\') AS subject_label,
                        TRIM(CONCAT(COALESCE(tu.prenom, \'\'), \' \', COALESCE(tu.nom, \'\'))) AS teacher_name
                 FROM teacher_live_sessions tls
                 INNER JOIN groupes g ON g.id = tls.groupe_id
                 LEFT JOIN matieres m ON m.id = g.matiere_id
                 INNER JOIN enseignants ens ON ens.id = tls.enseignant_id
                 INNER JOIN users tu ON tu.id = ens.user_id
                 WHERE tls.id = ?
                 LIMIT 1'
            );
            $meta->execute([(int) $row['id']]);
            $mr = $meta->fetch();
            if ($mr) {
                $subjectLabel = (string) ($mr['subject_label'] ?? '');
                $teacherName = trim((string) ($mr['teacher_name'] ?? ''));
            }
        } catch (\Throwable) {
            // optional meta
        }

        Response::success([
            'token' => $token,
            'channel' => $channel,
            'uid' => $uidRtc,
            'app_id' => $appId,
            'title' => (string) ($row['title'] ?? ''),
            'subject' => $subjectLabel,
            'teacher_name' => $teacherName,
        ]);
    }

    private function agoraUidFromJwtSub(int $jwtUid): int
    {
        if ($jwtUid < 1) {
            return 1;
        }

        return $jwtUid % 2000000007;
    }

    private function buildAgoraToken(string $channel, int $uid, int $role): string
    {
        $appId = trim((string) ($_ENV['AGORA_APP_ID'] ?? ''));
        $cert = trim((string) ($_ENV['AGORA_APP_CERTIFICATE'] ?? ''));
        if ($appId === '' || $cert === '') {
            return '';
        }
        $expire = (int) ($_ENV['AGORA_TOKEN_TTL'] ?? 3600);
        require_once dirname(__DIR__, 2) . '/third_party/agora/RtcTokenBuilder2.php';

        return \RtcTokenBuilder2::buildTokenWithUid(
            $appId,
            $cert,
            $channel,
            $uid,
            $role,
            $expire,
            $expire
        );
    }
}
