<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\LiveChatRedisPublisher;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

/**
 * REST-style endpoints for the standalone Teacher Web Panel (`/api/teacher/*`).
 * Requires JWT role `prof` (legacy centre teacher account linked via `enseignants.user_id`).
 */
final class TeacherPanelController
{
    public function dashboardSummary(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();

        $out = [
            'total_groups' => 0,
            'total_students' => 0,
            'lessons_published' => 0,
            'live_classes_this_month' => 0,
            'avg_grade' => 0.0,
            'recent_groups' => [],
            'upcoming_sessions' => [],
            'recent_attendance' => [],
        ];

        try {
            $st = $pdo->prepare('SELECT COUNT(*) FROM groupes WHERE enseignant_id = ?');
            $st->execute([$ensId]);
            $out['total_groups'] = (int) $st->fetchColumn();

            $st = $pdo->prepare(
                'SELECT COUNT(*) FROM etudiants e INNER JOIN groupes g ON g.id = e.groupe_id WHERE g.enseignant_id = ?'
            );
            $st->execute([$ensId]);
            $out['total_students'] = (int) $st->fetchColumn();

            $st = $pdo->prepare(
                'SELECT g.id, g.nom AS name, n.nom_fr AS niveau_nom,
                        (SELECT COUNT(*) FROM etudiants e WHERE e.groupe_id = g.id) AS student_count
                 FROM groupes g
                 LEFT JOIN niveaux_scolaires n ON n.id = g.niveau_id
                 WHERE g.enseignant_id = ?
                 ORDER BY g.nom ASC
                 LIMIT 5'
            );
            $st->execute([$ensId]);
            foreach ($st->fetchAll() as $r) {
                $out['recent_groups'][] = [
                    'id' => (int) ($r['id'] ?? 0),
                    'name' => (string) ($r['name'] ?? ''),
                    'niveau_nom' => (string) ($r['niveau_nom'] ?? ''),
                    'student_count' => (int) ($r['student_count'] ?? 0),
                ];
            }
        } catch (\Throwable) {
            // groupes / etudiants schema mismatch — keep zeros
        }

        try {
            $st = $pdo->prepare('SELECT COUNT(*) FROM teacher_lessons WHERE enseignant_id = ?');
            $st->execute([$ensId]);
            $out['lessons_published'] = (int) $st->fetchColumn();
        } catch (\Throwable) {
        }

        try {
            $st = $pdo->prepare(
                'SELECT COUNT(*) FROM teacher_live_sessions
                 WHERE enseignant_id = ?
                   AND YEAR(starts_at) = YEAR(CURRENT_DATE())
                   AND MONTH(starts_at) = MONTH(CURRENT_DATE())'
            );
            $st->execute([$ensId]);
            $out['live_classes_this_month'] = (int) $st->fetchColumn();

            $st = $pdo->prepare(
                'SELECT s.id, s.title, s.starts_at, s.status, g.nom AS group_name
                 FROM teacher_live_sessions s
                 INNER JOIN groupes g ON g.id = s.groupe_id
                 WHERE s.enseignant_id = ?
                   AND s.status IN (\'scheduled\', \'live\')
                   AND s.starts_at >= NOW() - INTERVAL 1 DAY
                 ORDER BY s.starts_at ASC
                 LIMIT 8'
            );
            $st->execute([$ensId]);
            foreach ($st->fetchAll() as $r) {
                $out['upcoming_sessions'][] = [
                    'id' => (int) ($r['id'] ?? 0),
                    'title' => (string) ($r['title'] ?? ''),
                    'starts_at' => (string) ($r['starts_at'] ?? ''),
                    'status' => (string) ($r['status'] ?? ''),
                    'group_name' => (string) ($r['group_name'] ?? ''),
                ];
            }
        } catch (\Throwable) {
        }

        try {
            $st = $pdo->prepare(
                'SELECT ROUND(AVG(ge.score / NULLIF(ge.max_score, 0) * 20), 2) AS avg_grade
                 FROM teacher_grade_entries ge
                 INNER JOIN groupes g ON g.id = ge.groupe_id
                 WHERE g.enseignant_id = ?'
            );
            $st->execute([$ensId]);
            $avg = $st->fetchColumn();
            $out['avg_grade'] = $avg !== null && $avg !== false ? (float) $avg : 0.0;
        } catch (\Throwable) {
        }

        try {
            $nameExpr = $this->sqlUserFullNameExpr($pdo, 'u');
            $st = $pdo->prepare(
                "SELECT m.session_date, m.status,
                        {$nameExpr} AS student_name,
                        g.nom AS group_name
                 FROM teacher_attendance_marks m
                 INNER JOIN etudiants e ON e.id = m.etudiant_id
                 INNER JOIN users u ON u.id = e.user_id
                 INNER JOIN groupes g ON g.id = m.groupe_id
                 WHERE g.enseignant_id = ?
                 ORDER BY m.session_date DESC, m.id DESC
                 LIMIT 10"
            );
            $st->execute([$ensId]);
            foreach ($st->fetchAll() as $r) {
                $out['recent_attendance'][] = [
                    'date' => (string) ($r['session_date'] ?? ''),
                    'status' => (string) ($r['status'] ?? ''),
                    'student_name' => (string) ($r['student_name'] ?? ''),
                    'group_name' => (string) ($r['group_name'] ?? ''),
                ];
            }
        } catch (\Throwable) {
        }

        // Backward-compatible aliases for older clients
        $out['groups_count'] = $out['total_groups'];
        $out['students_count'] = $out['total_students'];
        $out['upcoming_live'] = $out['upcoming_sessions'];

        Response::success($out);
    }

    public function groupsIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        try {
            $matiereJoin = '';
            $matiereSelect = 'NULL AS matiere_nom';
            if ($this->dbHasColumn($pdo, 'groupes', 'matiere_id')) {
                $matiereJoin = 'LEFT JOIN matieres m ON m.id = g.matiere_id';
                $matiereSelect = 'm.nom AS matiere_nom';
            }
            $st = $pdo->prepare(
                "SELECT g.*, n.nom_fr AS niveau_nom, {$matiereSelect},
                    (SELECT COUNT(*) FROM etudiants e WHERE e.groupe_id = g.id) AS students_count
             FROM groupes g
             LEFT JOIN niveaux_scolaires n ON n.id = g.niveau_id
             {$matiereJoin}
             WHERE g.enseignant_id = ?
             ORDER BY g.nom ASC"
            );
            $st->execute([$ensId]);
            Response::success(['items' => $st->fetchAll()]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function groupsStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_id' => 'required|int',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $cols = ['nom', 'niveau_id', 'enseignant_id', 'type_cours', 'capacite'];
        $vals = [
            trim((string) $body['nom']),
            (int) $body['niveau_id'],
            $ensId,
            (string) $body['type_cours'],
            isset($body['capacite']) ? (int) $body['capacite'] : 0,
        ];
        if ($this->dbHasColumn($pdo, 'groupes', 'matiere_id')) {
            $cols[] = 'matiere_id';
            $vals[] = isset($body['matiere_id']) ? (int) $body['matiere_id'] : null;
        }
        if ($this->dbHasColumn($pdo, 'groupes', 'date_debut')) {
            $cols[] = 'date_debut';
            $vals[] = $this->nullableDate($body['date_debut'] ?? null);
        }
        if ($this->dbHasColumn($pdo, 'groupes', 'date_fin')) {
            $cols[] = 'date_fin';
            $vals[] = $this->nullableDate($body['date_fin'] ?? null);
        }
        if ($this->dbHasColumn($pdo, 'groupes', 'created_at')) {
            $cols[] = 'created_at';
            $vals[] = date('Y-m-d H:i:s');
        }
        $ph = implode(', ', array_fill(0, count($vals), '?'));
        $st = $pdo->prepare('INSERT INTO groupes (' . implode(', ', $cols) . ') VALUES (' . $ph . ')');
        $st->execute($vals);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function groupsUpdate(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $this->assertOwnGroup($pdo = Database::pdo(), $ensId, $id);

        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_id' => 'required|int',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);

        $set = ['nom = ?', 'niveau_id = ?', 'type_cours = ?', 'capacite = ?'];
        $exec = [
            trim((string) $body['nom']),
            (int) $body['niveau_id'],
            (string) $body['type_cours'],
            isset($body['capacite']) ? (int) $body['capacite'] : 0,
        ];
        if ($this->dbHasColumn($pdo, 'groupes', 'matiere_id')) {
            $set[] = 'matiere_id = ?';
            $exec[] = isset($body['matiere_id']) ? (int) $body['matiere_id'] : null;
        }
        if ($this->dbHasColumn($pdo, 'groupes', 'date_debut')) {
            $set[] = 'date_debut = ?';
            $exec[] = $this->nullableDate($body['date_debut'] ?? null);
        }
        if ($this->dbHasColumn($pdo, 'groupes', 'date_fin')) {
            $set[] = 'date_fin = ?';
            $exec[] = $this->nullableDate($body['date_fin'] ?? null);
        }
        $exec[] = $id;
        $exec[] = $ensId;
        $sql = 'UPDATE groupes SET ' . implode(', ', $set) . ' WHERE id = ? AND enseignant_id = ?';
        $st = $pdo->prepare($sql);
        $st->execute($exec);
        Response::success(['updated' => true]);
    }

    public function groupsDestroy(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $id);
        $pdo->prepare('UPDATE etudiants SET groupe_id = NULL WHERE groupe_id = ?')->execute([$id]);
        $pdo->prepare('DELETE FROM groupes WHERE id = ? AND enseignant_id = ?')->execute([$id, $ensId]);
        Response::success(['deleted' => true]);
    }

    public function groupsAddStudent(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $gid = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        $body = $request->json();
        $sid = (int) ($body['student_id'] ?? $body['etudiant_id'] ?? 0);
        if ($sid <= 0) {
            Response::error('student_id requis', 422);
        }
        $pdo->prepare('UPDATE etudiants SET groupe_id = ? WHERE id = ?')->execute([$gid, $sid]);
        Response::success(['added' => true]);
    }

    public function groupsRemoveStudent(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $gid = (int) ($request->routeParams['id'] ?? 0);
        $sid = (int) ($request->routeParams['studentId'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        $pdo->prepare('UPDATE etudiants SET groupe_id = NULL WHERE id = ? AND groupe_id = ?')->execute([$sid, $gid]);
        Response::success(['removed' => true]);
    }

    public function studentsSearch(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $q = trim((string) ($request->query['q'] ?? ''));
        $pdo = Database::pdo();
        $params = [$ensId];
        $statusPred = $this->sqlUserStatusActivePredicate($pdo, 'u');
        $np = $this->sqlUserNomPrenomSelect($pdo, 'u');
        $order = $this->sqlUserOrderByName($pdo, 'u');
        $sql = "SELECT e.id, e.numero_etudiant, e.status, {$np}, u.email, e.groupe_id
                FROM etudiants e
                INNER JOIN users u ON u.id = e.user_id
                WHERE {$statusPred}
                  AND (e.groupe_id IS NULL OR EXISTS (
                      SELECT 1 FROM groupes g WHERE g.id = e.groupe_id AND g.enseignant_id = ?
                  )) ";
        if ($q !== '') {
            [$clause, $extra] = $this->sqlUserSearchLikeClause($pdo, 'u', '%' . $q . '%');
            $sql .= ' AND ' . $clause . ' ';
            array_push($params, ...$extra);
        }
        $sql .= ' ORDER BY ' . $order . ' LIMIT 40';
        $st = $pdo->prepare($sql);
        $st->execute($params);
        Response::success(['items' => $st->fetchAll()]);
    }

    /**
     * GET /api/teacher/students — every student in any of the teacher's groups,
     * enriched with attendance % and average grade. Optional filters:
     *   ?group_id=12   restrict to a single group
     *   ?search=foo    fuzzy match on name / email / numero_etudiant
     */
    public function studentsIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $groupId = (int) ($request->query['group_id'] ?? $request->query['groupe_id'] ?? 0);
        $search = trim((string) ($request->query['search'] ?? $request->query['q'] ?? ''));

        $pdo = Database::pdo();
        $where = 'g.enseignant_id = ?';
        $params = [$ensId];
        if ($groupId > 0) {
            $where .= ' AND g.id = ?';
            $params[] = $groupId;
        }
        if ($search !== '') {
            $like = '%' . $search . '%';
            [$clause, $extra] = $this->sqlUserSearchLikeClause($pdo, 'u', $like);
            $where .= ' AND ' . $clause;
            array_push($params, ...$extra);
        }

        $np = $this->sqlUserNomPrenomSelect($pdo, 'u');
        $tel = $this->sqlUserTelephoneSelect($pdo, 'u', 'e');
        $order = $this->sqlUserOrderByName($pdo, 'u');
        $sql = "SELECT
                    e.id,
                    e.numero_etudiant,
                    e.status,
                    e.groupe_id,
                    {$np},
                    u.email,
                    {$tel},
                    g.id   AS groupe_id_ref,
                    g.nom  AS groupe_nom,
                    (
                        SELECT ROUND(
                            SUM(CASE WHEN m.status = 'present' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0)
                        , 1)
                        FROM teacher_attendance_marks m
                        WHERE m.etudiant_id = e.id
                    ) AS attendance_pct,
                    (
                        SELECT ROUND(AVG(ge.score / NULLIF(ge.max_score, 0) * 20), 2)
                        FROM teacher_grade_entries ge
                        WHERE ge.etudiant_id = e.id
                    ) AS avg_grade
                FROM etudiants e
                INNER JOIN users u ON u.id = e.user_id
                INNER JOIN groupes g ON g.id = e.groupe_id
                WHERE {$where}
                ORDER BY {$order}";
        $st = $pdo->prepare($sql);
        try {
            $st->execute($params);
        } catch (\Throwable) {
            Response::success(['items' => [], 'count' => 0]);
        }

        $rows = $st->fetchAll();
        $items = [];
        foreach ($rows as $r) {
            $items[] = [
                'id' => (int) $r['id'],
                'numero_etudiant' => (string) ($r['numero_etudiant'] ?? ''),
                'status' => (string) ($r['status'] ?? 'actif'),
                'nom' => (string) ($r['nom'] ?? ''),
                'prenom' => (string) ($r['prenom'] ?? ''),
                'full_name' => trim(((string) $r['prenom']) . ' ' . ((string) $r['nom'])),
                'email' => (string) ($r['email'] ?? ''),
                'telephone' => (string) ($r['telephone'] ?? ''),
                'groups' => [
                    ['id' => (int) ($r['groupe_id_ref'] ?? 0), 'nom' => (string) ($r['groupe_nom'] ?? '')],
                ],
                'attendance_pct' => $r['attendance_pct'] !== null ? (float) $r['attendance_pct'] : null,
                'avg_grade' => $r['avg_grade'] !== null ? (float) $r['avg_grade'] : null,
            ];
        }
        Response::success(['items' => $items, 'count' => count($items)]);
    }

    /**
     * POST /api/teacher/students — create a student account, attach to a teacher group,
     * link a parent contact, and email the welcome credentials.
     */
    public function studentsStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'prenom' => 'required|min:1',
            'nom' => 'required|min:1',
            'email' => 'required|min:5',
            'groupe_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);

        $email = strtolower(trim((string) $body['email']));
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            Response::error('Email invalide', 422);
        }
        $groupeId = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $groupeId);

        $exists = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
        $exists->execute([$email]);
        if ($exists->fetch()) {
            Response::error('Cet email est déjà utilisé', 409);
        }

        $tempPassword = bin2hex(random_bytes(4));
        $hash = password_hash($tempPassword, PASSWORD_BCRYPT);

        $pdo->beginTransaction();
        try {
            $userId = $this->insertCentreUserAccount(
                $pdo,
                $email,
                $hash,
                trim((string) $body['nom']),
                trim((string) $body['prenom']),
                trim((string) ($body['telephone'] ?? '')),
                'etudiant'
            );

            $numero = $this->generateBasicStudentNumber($pdo);
            $niveauLabel = 'Général';
            try {
                $ns = $pdo->prepare(
                    'SELECT n.nom_fr FROM groupes g LEFT JOIN niveaux_scolaires n ON n.id = g.niveau_id WHERE g.id = ? LIMIT 1'
                );
                $ns->execute([$groupeId]);
                $niveauLabel = (string) ($ns->fetchColumn() ?: 'Général');
            } catch (\Throwable) {
            }

            $eCols = ['user_id', 'numero_etudiant', 'nom_parent', 'telephone'];
            $eVals = [
                $userId,
                $numero,
                trim((string) ($body['parent_nom'] ?? '')),
                trim((string) ($body['telephone'] ?? '')),
            ];
            if ($this->dbHasColumn($pdo, 'etudiants', 'niveau_scolaire')) {
                $eCols[] = 'niveau_scolaire';
                $eVals[] = $niveauLabel;
            }
            $eCols[] = 'groupe_id';
            $eVals[] = $groupeId;
            $eCols[] = 'status';
            $eVals[] = 'actif';
            if ($this->dbHasColumn($pdo, 'etudiants', 'date_inscription')) {
                $eCols[] = 'date_inscription';
                $eVals[] = date('Y-m-d');
            }
            if ($this->dbHasColumn($pdo, 'etudiants', 'frais_inscription')) {
                $eCols[] = 'frais_inscription';
                $eVals[] = 0;
            }
            if ($this->dbHasColumn($pdo, 'etudiants', 'montant_mensuel')) {
                $eCols[] = 'montant_mensuel';
                $eVals[] = 0;
            }
            if ($this->dbHasColumn($pdo, 'etudiants', 'pack_id')) {
                $eCols[] = 'pack_id';
                $eVals[] = null;
            }
            if ($this->dbHasColumn($pdo, 'etudiants', 'type_cours')) {
                $eCols[] = 'type_cours';
                $eVals[] = 'presentiel';
            }
            if ($this->dbHasColumn($pdo, 'etudiants', 'created_at')) {
                $eCols[] = 'created_at';
                $eVals[] = date('Y-m-d H:i:s');
            }
            $eph = implode(', ', array_fill(0, count($eVals), '?'));
            $e = $pdo->prepare('INSERT INTO etudiants (' . implode(', ', $eCols) . ') VALUES (' . $eph . ')');
            $e->execute($eVals);
            $studentId = (int) $pdo->lastInsertId();

            $parentEmail = trim((string) ($body['parent_email'] ?? ''));
            $parentName = trim((string) ($body['parent_nom'] ?? ''));
            $parentPhone = trim((string) ($body['parent_telephone'] ?? ''));
            if ($parentEmail !== '' && filter_var($parentEmail, FILTER_VALIDATE_EMAIL)) {
                $this->ensureParentLink($pdo, $studentId, $parentName, $parentEmail, $parentPhone);
            }
            $pdo->commit();
        } catch (\Throwable $ex) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Création de l’étudiant impossible', 500);
        }

        $this->sendWelcomeEmail($email, trim(((string) $body['prenom']) . ' ' . ((string) $body['nom'])), $tempPassword);

        Response::success([
            'id' => $studentId,
            'user_id' => $userId,
            'numero_etudiant' => $numero,
            'email' => $email,
            'temp_password_sent' => true,
        ], 201);
    }

    public function studentsUpdate(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $pdo = Database::pdo();
        $this->assertStudentInOwnGroup($pdo, $ensId, $id);

        $fields = [];
        $params = [];
        if (isset($body['prenom']) || isset($body['nom'])) {
            $p = trim((string) ($body['prenom'] ?? ''));
            $n = trim((string) ($body['nom'] ?? ''));
            if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
                if (isset($body['prenom'])) {
                    $fields[] = 'u.prenom = ?';
                    $params[] = $p;
                }
                if (isset($body['nom'])) {
                    $fields[] = 'u.nom = ?';
                    $params[] = $n;
                }
            } elseif ($this->dbHasColumn($pdo, 'users', 'name')) {
                $fields[] = 'u.name = ?';
                $params[] = trim($p . ' ' . $n);
            }
        }
        if (isset($body['email'])) {
            $email = strtolower(trim((string) $body['email']));
            if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
                Response::error('Email invalide', 422);
            }
            $fields[] = 'u.email = ?';
            $params[] = $email;
        }
        if (isset($body['telephone'])) {
            if ($this->dbHasColumn($pdo, 'users', 'telephone')) {
                $fields[] = 'u.telephone = ?';
                $params[] = trim((string) $body['telephone']);
            } else {
                $fields[] = 'e.telephone = ?';
                $params[] = trim((string) $body['telephone']);
            }
        }
        if ($fields === []) {
            Response::success(['updated' => false]);
        }
        $params[] = $id;
        $sql = 'UPDATE etudiants e
                INNER JOIN users u ON u.id = e.user_id
                SET ' . implode(', ', $fields) . '
                WHERE e.id = ?';
        $st = $pdo->prepare($sql);
        $st->execute($params);
        Response::success(['updated' => true]);
    }

    /**
     * DELETE /api/teacher/students/{id} — detach the student from any of the
     * teacher's groups but never delete the underlying user/etudiant row.
     */
    public function studentsDestroy(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->assertStudentInOwnGroup($pdo, $ensId, $id);

        $st = $pdo->prepare(
            'UPDATE etudiants e
             INNER JOIN groupes g ON g.id = e.groupe_id
             SET e.groupe_id = NULL
             WHERE e.id = ? AND g.enseignant_id = ?'
        );
        $st->execute([$id, $ensId]);
        Response::success(['removed' => true]);
    }

    /**
     * PUT /api/teacher/students/{id}/move-group — reassign the student between
     * two groups owned by the same teacher.
     */
    public function studentsMoveGroup(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'from_group_id' => 'required|int',
            'to_group_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $from = (int) $body['from_group_id'];
        $to = (int) $body['to_group_id'];
        $this->assertOwnGroup($pdo, $ensId, $from);
        $this->assertOwnGroup($pdo, $ensId, $to);
        $this->assertStudentInOwnGroup($pdo, $ensId, $id);

        $st = $pdo->prepare('UPDATE etudiants SET groupe_id = ? WHERE id = ? AND groupe_id = ?');
        $st->execute([$to, $id, $from]);
        if ($st->rowCount() === 0) {
            Response::error('Étudiant n’est pas dans le groupe source', 404);
        }
        Response::success(['moved' => true, 'to_group_id' => $to]);
    }

    /* ----------------- Courses -------------------------------------------- */

    public function coursesIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();

        try {
            $st = $pdo->prepare(
                'SELECT c.id, c.titre, c.matiere, c.description, c.created_at, c.updated_at,
                        (SELECT COUNT(*) FROM teacher_course_lessons l WHERE l.course_id = c.id) AS lesson_count
                 FROM teacher_courses c
                 WHERE c.enseignant_id = ?
                 ORDER BY c.updated_at DESC'
            );
            $st->execute([$ensId]);
            $rows = $st->fetchAll();

            if ($rows === []) {
                Response::success(['items' => []]);
            }

            $ids = array_map(static fn ($r) => (int) $r['id'], $rows);
            $in = implode(',', array_fill(0, count($ids), '?'));

            $gst = $pdo->prepare(
                "SELECT cg.course_id, cg.groupe_id, g.nom
                 FROM teacher_course_groups cg
                 INNER JOIN groupes g ON g.id = cg.groupe_id
                 WHERE cg.course_id IN ({$in})"
            );
            $gst->execute($ids);
            $byCourse = [];
            foreach ($gst->fetchAll() as $g) {
                $byCourse[(int) $g['course_id']][] = [
                    'id' => (int) $g['groupe_id'],
                    'nom' => (string) $g['nom'],
                ];
            }

            $pst = $pdo->prepare(
                "SELECT course_id, COUNT(DISTINCT lesson_id) AS done
                 FROM teacher_course_lesson_progress
                 WHERE course_id IN ({$in}) AND completed_at IS NOT NULL
                 GROUP BY course_id"
            );
            $pst->execute($ids);
            $progress = [];
            foreach ($pst->fetchAll() as $p) {
                $progress[(int) $p['course_id']] = (int) $p['done'];
            }

            $items = [];
            foreach ($rows as $r) {
                $cid = (int) $r['id'];
                $items[] = [
                    'id' => $cid,
                    'titre' => (string) $r['titre'],
                    'matiere' => (string) $r['matiere'],
                    'description' => (string) ($r['description'] ?? ''),
                    'groups' => $byCourse[$cid] ?? [],
                    'lesson_count' => (int) $r['lesson_count'],
                    'completed_lesson_count' => $progress[$cid] ?? 0,
                    'created_at' => (string) $r['created_at'],
                    'updated_at' => (string) $r['updated_at'],
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::error('Table teacher_courses absente — exécutez docs/sql/28_courses.sql', 503);
        }
    }

    public function coursesStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'titre' => 'required|min:2',
            'matiere' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);

        $groupIds = $this->sanitizeIntList($body['groupe_ids'] ?? []);
        $pdo = Database::pdo();
        foreach ($groupIds as $gid) {
            $this->assertOwnGroup($pdo, $ensId, $gid);
        }

        $pdo->beginTransaction();
        try {
            $st = $pdo->prepare(
                'INSERT INTO teacher_courses (enseignant_id, titre, matiere, description) VALUES (?,?,?,?)'
            );
            $st->execute([
                $ensId,
                trim((string) $body['titre']),
                trim((string) $body['matiere']),
                isset($body['description']) ? trim((string) $body['description']) : null,
            ]);
            $courseId = (int) $pdo->lastInsertId();

            if ($groupIds !== []) {
                $ins = $pdo->prepare('INSERT IGNORE INTO teacher_course_groups (course_id, groupe_id) VALUES (?,?)');
                foreach ($groupIds as $gid) {
                    $ins->execute([$courseId, $gid]);
                }
            }
            $pdo->commit();
            Response::success(['id' => $courseId], 201);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Table teacher_courses absente — exécutez docs/sql/28_courses.sql', 503);
        }
    }

    public function coursesUpdate(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);

        $fields = [];
        $params = [];
        foreach (['titre', 'matiere', 'description'] as $col) {
            if (isset($body[$col])) {
                $fields[] = "{$col} = ?";
                $params[] = trim((string) $body[$col]);
            }
        }
        if ($fields !== []) {
            $params[] = $id;
            $st = $pdo->prepare('UPDATE teacher_courses SET ' . implode(', ', $fields) . ' WHERE id = ?');
            $st->execute($params);
        }

        if (array_key_exists('groupe_ids', $body)) {
            $groupIds = $this->sanitizeIntList($body['groupe_ids']);
            foreach ($groupIds as $gid) {
                $this->assertOwnGroup($pdo, $ensId, $gid);
            }
            $pdo->prepare('DELETE FROM teacher_course_groups WHERE course_id = ?')->execute([$id]);
            if ($groupIds !== []) {
                $ins = $pdo->prepare('INSERT IGNORE INTO teacher_course_groups (course_id, groupe_id) VALUES (?,?)');
                foreach ($groupIds as $gid) {
                    $ins->execute([$id, $gid]);
                }
            }
        }
        Response::success(['updated' => true]);
    }

    public function coursesDestroy(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);

        $pdo->prepare('DELETE FROM teacher_course_lesson_progress WHERE course_id = ?')->execute([$id]);
        $pdo->prepare('DELETE FROM teacher_course_lessons WHERE course_id = ?')->execute([$id]);
        $pdo->prepare('DELETE FROM teacher_course_groups WHERE course_id = ?')->execute([$id]);
        $pdo->prepare('DELETE FROM teacher_courses WHERE id = ? AND enseignant_id = ?')->execute([$id, $ensId]);
        Response::success(['deleted' => true]);
    }

    public function coursesLessonsIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);

        $st = $pdo->prepare(
            'SELECT cl.lesson_id, cl.position, l.title, l.description, l.lesson_date,
                    l.file_path, l.mime_type, l.created_at
             FROM teacher_course_lessons cl
             INNER JOIN teacher_lessons l ON l.id = cl.lesson_id
             WHERE cl.course_id = ?
             ORDER BY cl.position ASC, cl.lesson_id ASC'
        );
        $st->execute([$id]);
        Response::success(['items' => $st->fetchAll()]);
    }

    public function coursesLessonsAdd(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $lessonId = (int) ($body['lesson_id'] ?? 0);
        $position = (int) ($body['position'] ?? 0);
        if ($lessonId <= 0) {
            Response::error('lesson_id requis', 422);
        }

        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);
        $st = $pdo->prepare('SELECT id FROM teacher_lessons WHERE id = ? AND enseignant_id = ? LIMIT 1');
        $st->execute([$lessonId, $ensId]);
        if (!$st->fetch()) {
            Response::error('Leçon introuvable', 404);
        }

        $ins = $pdo->prepare(
            'INSERT INTO teacher_course_lessons (course_id, lesson_id, position) VALUES (?,?,?)
             ON DUPLICATE KEY UPDATE position = VALUES(position)'
        );
        $ins->execute([$id, $lessonId, $position]);
        $pdo->prepare('UPDATE teacher_courses SET updated_at = NOW() WHERE id = ?')->execute([$id]);
        Response::success(['added' => true]);
    }

    public function coursesLessonsReorder(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $ids = $this->sanitizeIntList($body['lesson_ids'] ?? []);
        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);

        $upd = $pdo->prepare('UPDATE teacher_course_lessons SET position = ? WHERE course_id = ? AND lesson_id = ?');
        foreach ($ids as $i => $lessonId) {
            $upd->execute([$i, $id, $lessonId]);
        }
        $pdo->prepare('UPDATE teacher_courses SET updated_at = NOW() WHERE id = ?')->execute([$id]);
        Response::success(['reordered' => true, 'count' => count($ids)]);
    }

    public function coursesLessonsDestroy(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $lessonId = (int) ($request->routeParams['lessonId'] ?? 0);
        $pdo = Database::pdo();
        $this->assertOwnCourse($pdo, $ensId, $id);
        $pdo->prepare('DELETE FROM teacher_course_lessons WHERE course_id = ? AND lesson_id = ?')
            ->execute([$id, $lessonId]);
        Response::success(['removed' => true]);
    }

    public function lessonsIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $groupeId = (int) ($request->query['group_id'] ?? $request->query['groupe_id'] ?? 0);
        $pdo = Database::pdo();
        try {
            if ($groupeId > 0) {
                $this->assertOwnGroup($pdo, $ensId, $groupeId);
                $st = $pdo->prepare(
                    'SELECT * FROM teacher_lessons WHERE enseignant_id = ? AND groupe_id = ? ORDER BY lesson_date DESC, id DESC'
                );
                $st->execute([$ensId, $groupeId]);
            } else {
                $st = $pdo->prepare(
                    'SELECT * FROM teacher_lessons WHERE enseignant_id = ? ORDER BY lesson_date DESC, id DESC LIMIT 100'
                );
                $st->execute([$ensId]);
            }
            Response::success(['items' => $st->fetchAll()]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function lessonsStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'groupe_id' => 'required|int',
            'title' => 'required|min:2',
        ]);
        Validator::failIfAny($errors);
        $groupeId = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $groupeId);

        $filePath = null;
        $mime = null;
        if (!empty($body['file_base64']) && !empty($body['file_name'])) {
            [$filePath, $mime] = $this->storeLessonFile((string) $body['file_base64'], (string) $body['file_name']);
        }

        try {
            $st = $pdo->prepare(
                'INSERT INTO teacher_lessons (groupe_id, enseignant_id, title, description, lesson_date, file_path, mime_type)
                 VALUES (?, ?, ?, ?, ?, ?, ?)'
            );
            $st->execute([
                $groupeId,
                $ensId,
                trim((string) $body['title']),
                isset($body['description']) ? trim((string) $body['description']) : null,
                $this->nullableDate($body['lesson_date'] ?? null),
                $filePath,
                $mime,
            ]);
            $lessonId = (int) $pdo->lastInsertId();
        } catch (\Throwable) {
            Response::error('Table teacher_lessons absente — exécutez docs/sql/27_teacher_panel.sql', 503);
        }

        $userIds = $this->studentUserIdsForGroup($pdo, $groupeId);
        $this->sendFcmToUsers(
            $userIds,
            'Nouvelle leçon',
            (string) $body['title'],
            ['type' => 'teacher_lesson', 'lesson_id' => (string) $lessonId, 'groupe_id' => (string) $groupeId]
        );

        Response::success(['id' => $lessonId], 201);
    }

    public function liveIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        try {
            $st = $pdo->prepare(
                'SELECT * FROM teacher_live_sessions WHERE enseignant_id = ? ORDER BY starts_at DESC LIMIT 50'
            );
            $st->execute([$ensId]);
            Response::success(['items' => $st->fetchAll()]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function liveStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'groupe_id' => 'required|int',
            'title' => 'required|min:2',
            'starts_at' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);
        $groupeId = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $groupeId);

        $startsAt = trim((string) $body['starts_at']);
        $duration = max(15, (int) ($body['duration_minutes'] ?? 60));
        $channel = 'tlive_' . bin2hex(random_bytes(8));
        $mode = (string) ($body['mode'] ?? 'schedule');
        $status = $mode === 'now' ? 'live' : 'scheduled';

        try {
            $st = $pdo->prepare(
                'INSERT INTO teacher_live_sessions (groupe_id, enseignant_id, title, starts_at, duration_minutes, status, agora_channel)
                 VALUES (?, ?, ?, ?, ?, ?, ?)'
            );
            $st->execute([$groupeId, $ensId, trim((string) $body['title']), $startsAt, $duration, $status, $channel]);
            $sid = (int) $pdo->lastInsertId();
        } catch (\Throwable) {
            Response::error('Table teacher_live_sessions absente — exécutez docs/sql/27_teacher_panel.sql', 503);
        }

        $token = $this->buildAgoraToken($channel, (int) ($request->user->sub ?? 0), \RtcTokenBuilder2::ROLE_PUBLISHER);
        $joinPath = '/student/live-teacher?id=' . $sid;

        $userIds = $this->studentUserIdsForGroup($pdo, $groupeId);
        $parentIds = $this->parentUserIdsForStudents($pdo, $userIds);
        $notify = array_values(array_unique(array_merge($userIds, $parentIds)));
        $this->sendFcmToUsers(
            $notify,
            'Cours en direct',
            (string) $body['title'],
            [
                'type' => 'live_started',
                'session_id' => (string) $sid,
                'channel' => $channel,
                'route' => $joinPath,
            ]
        );

        Response::success([
            'id' => $sid,
            'agora_channel' => $channel,
            'agora_token' => $token,
            'join_hint' => $joinPath,
            'status' => $status,
        ], 201);
    }

    public function homeworkIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $gid = (int) ($request->query['group_id'] ?? 0);
        $pdo = Database::pdo();
        try {
            if ($gid > 0) {
                $this->assertOwnGroup($pdo, $ensId, $gid);
                $st = $pdo->prepare(
                    'SELECT * FROM teacher_homework WHERE enseignant_id = ? AND groupe_id = ? ORDER BY due_date DESC'
                );
                $st->execute([$ensId, $gid]);
            } else {
                $st = $pdo->prepare('SELECT * FROM teacher_homework WHERE enseignant_id = ? ORDER BY id DESC LIMIT 80');
                $st->execute([$ensId]);
            }
            Response::success(['items' => $st->fetchAll()]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function homeworkStore(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        Validator::failIfAny(Validator::validate($body, [
            'groupe_id' => 'required|int',
            'title' => 'required|min:2',
        ]));
        $gid = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        try {
            $st = $pdo->prepare(
                'INSERT INTO teacher_homework (groupe_id, enseignant_id, title, description, due_date) VALUES (?,?,?,?,?)'
            );
            $st->execute([
                $gid,
                $ensId,
                trim((string) $body['title']),
                isset($body['description']) ? trim((string) $body['description']) : null,
                $this->nullableDate($body['due_date'] ?? null),
            ]);
            Response::success(['id' => (int) $pdo->lastInsertId()], 201);
        } catch (\Throwable) {
            Response::error('Table teacher_homework absente — exécutez docs/sql/27_teacher_panel.sql', 503);
        }
    }

    public function attendanceSave(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        Validator::failIfAny(Validator::validate($body, [
            'groupe_id' => 'required|int',
            'session_date' => 'required|min:8',
            'marks' => 'required',
        ]));
        $gid = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        $sessionDate = $this->nullableDate($body['session_date']);
        if ($sessionDate === null) {
            Response::error('session_date invalide (YYYY-MM-DD)', 422);
        }
        $marks = $body['marks'];
        if (!is_array($marks)) {
            Response::error('marks doit être un tableau', 422);
        }
        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_attendance_marks (groupe_id, etudiant_id, enseignant_id, session_date, status)
                 VALUES (?,?,?,?,?)
                 ON DUPLICATE KEY UPDATE status = VALUES(status)'
            );
            foreach ($marks as $row) {
                if (!is_array($row)) {
                    continue;
                }
                $eid = (int) ($row['etudiant_id'] ?? 0);
                $status = strtolower((string) ($row['status'] ?? 'present'));
                if (!in_array($status, ['present', 'absent', 'late'], true) || $eid <= 0) {
                    continue;
                }
                $ins->execute([$gid, $eid, $ensId, $sessionDate, $status]);
            }
            Response::success(['saved' => true]);
        } catch (\Throwable) {
            Response::error('Table teacher_attendance_marks absente — exécutez docs/sql/27_teacher_panel.sql', 503);
        }
    }

    /**
     * GET /api/teacher/attendance?groupe_id=&session_date=YYYY-MM-DD
     *
     * @return never
     */
    public function attendanceIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $gid = (int) ($request->query['groupe_id'] ?? $request->query['group_id'] ?? 0);
        $sessionRaw = (string) ($request->query['session_date'] ?? '');
        if ($gid <= 0 || strlen($sessionRaw) < 8) {
            Response::error('groupe_id et session_date requis', 422);
        }
        $sessionDate = $this->nullableDate($sessionRaw);
        if ($sessionDate === null) {
            Response::error('session_date invalide (YYYY-MM-DD)', 422);
        }
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        try {
            $st = $pdo->prepare(
                'SELECT etudiant_id, status FROM teacher_attendance_marks
                 WHERE groupe_id = ? AND enseignant_id = ? AND session_date = ?'
            );
            $st->execute([$gid, $ensId, $sessionDate]);
            $marks = [];
            foreach ($st->fetchAll() as $row) {
                $marks[] = [
                    'etudiant_id' => (int) ($row['etudiant_id'] ?? 0),
                    'status' => (string) ($row['status'] ?? 'present'),
                ];
            }
            Response::success(['marks' => $marks]);
        } catch (\Throwable) {
            Response::success(['marks' => []]);
        }
    }

    public function gradesSave(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $body = $request->json();
        Validator::failIfAny(Validator::validate($body, [
            'groupe_id' => 'required|int',
            'entries' => 'required',
        ]));
        $gid = (int) $body['groupe_id'];
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        $entries = $body['entries'];
        if (!is_array($entries)) {
            Response::error('entries doit être un tableau', 422);
        }
        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_grade_entries
                 (groupe_id, etudiant_id, enseignant_id, subject_label, exam_label, score, max_score)
                 VALUES (?,?,?,?,?,?,?)'
            );
            foreach ($entries as $row) {
                if (!is_array($row)) {
                    continue;
                }
                $eid = (int) ($row['etudiant_id'] ?? 0);
                if ($eid <= 0) {
                    continue;
                }
                $ins->execute([
                    $gid,
                    $eid,
                    $ensId,
                    (string) ($row['subject_label'] ?? ''),
                    (string) ($row['exam_label'] ?? ''),
                    (float) ($row['score'] ?? 0),
                    (float) ($row['max_score'] ?? 20),
                ]);
            }
            Response::success(['saved' => true]);
        } catch (\Throwable) {
            Response::error('Table teacher_grade_entries absente — exécutez docs/sql/27_teacher_panel.sql', 503);
        }
    }

    /**
     * GET /api/teacher/grades?groupe_id=
     *
     * Latest grade row per student in the group (by highest id).
     *
     * @return never
     */
    public function gradesIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $gid = (int) ($request->query['groupe_id'] ?? $request->query['group_id'] ?? 0);
        if ($gid <= 0) {
            Response::error('groupe_id requis', 422);
        }
        $pdo = Database::pdo();
        $this->assertOwnGroup($pdo, $ensId, $gid);
        try {
            $st = $pdo->prepare(
                'SELECT t1.etudiant_id, t1.subject_label, t1.exam_label, t1.score, t1.max_score
                 FROM teacher_grade_entries t1
                 INNER JOIN (
                   SELECT etudiant_id, MAX(id) AS max_id
                   FROM teacher_grade_entries
                   WHERE groupe_id = ? AND enseignant_id = ?
                   GROUP BY etudiant_id
                 ) t2 ON t1.etudiant_id = t2.etudiant_id AND t1.id = t2.max_id
                 WHERE t1.groupe_id = ? AND t1.enseignant_id = ?'
            );
            $st->execute([$gid, $ensId, $gid, $ensId]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $items[] = [
                    'etudiant_id' => (int) ($row['etudiant_id'] ?? 0),
                    'subject_label' => (string) ($row['subject_label'] ?? ''),
                    'exam_label' => (string) ($row['exam_label'] ?? ''),
                    'score' => (float) ($row['score'] ?? 0),
                    'max_score' => (float) ($row['max_score'] ?? 20),
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /** @var array<string, bool> */
    private static array $schemaColumnCache = [];

    private function dbHasColumn(PDO $pdo, string $table, string $column): bool
    {
        if (!preg_match('/^[a-zA-Z0-9_]+$/', $table) || !preg_match('/^[a-zA-Z0-9_]+$/', $column)) {
            return false;
        }
        $key = $table . '|' . $column;
        if (!array_key_exists($key, self::$schemaColumnCache)) {
            try {
                $q = $pdo->query('SHOW COLUMNS FROM `' . $table . '` LIKE ' . $pdo->quote($column));
                self::$schemaColumnCache[$key] = (bool) ($q && $q->fetch(PDO::FETCH_ASSOC));
            } catch (\Throwable) {
                self::$schemaColumnCache[$key] = false;
            }
        }

        return self::$schemaColumnCache[$key];
    }

    private function sqlUserNomPrenomSelect(PDO $pdo, string $alias = 'u'): string
    {
        if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
            return "{$alias}.nom, {$alias}.prenom";
        }
        if ($this->dbHasColumn($pdo, 'users', 'name')) {
            return "SUBSTRING_INDEX(TRIM(COALESCE({$alias}.name,'')), ' ', -1) AS nom,
                    SUBSTRING_INDEX(TRIM(COALESCE({$alias}.name,'')), ' ', 1) AS prenom";
        }

        return "'' AS nom, '' AS prenom";
    }

    private function sqlUserOrderByName(PDO $pdo, string $alias = 'u'): string
    {
        if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
            return "{$alias}.nom ASC, {$alias}.prenom ASC";
        }
        if ($this->dbHasColumn($pdo, 'users', 'name')) {
            return "{$alias}.name ASC";
        }

        return "{$alias}.id ASC";
    }

    private function sqlUserFullNameExpr(PDO $pdo, string $alias = 'u'): string
    {
        if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
            return "TRIM(CONCAT(COALESCE({$alias}.prenom, ''), ' ', COALESCE({$alias}.nom, '')))";
        }
        if ($this->dbHasColumn($pdo, 'users', 'name')) {
            return "TRIM(COALESCE({$alias}.name, ''))";
        }

        return "''";
    }

    private function sqlUserStatusActivePredicate(PDO $pdo, string $alias = 'u'): string
    {
        if (!$this->dbHasColumn($pdo, 'users', 'status')) {
            return '1=1';
        }

        return "({$alias}.status IN ('active','pending_approval'))";
    }

    private function sqlUserTelephoneSelect(PDO $pdo, string $uAlias, string $eAlias): string
    {
        if ($this->dbHasColumn($pdo, 'users', 'telephone')) {
            return "COALESCE(NULLIF({$uAlias}.telephone, ''), {$eAlias}.telephone) AS telephone";
        }

        return "{$eAlias}.telephone AS telephone";
    }

    /**
     * @return array{0: string, 1: list<mixed>}
     */
    private function sqlUserSearchLikeClause(PDO $pdo, string $alias, string $like): array
    {
        if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
            return ["({$alias}.nom LIKE ? OR {$alias}.prenom LIKE ? OR {$alias}.email LIKE ? OR e.numero_etudiant LIKE ?)", [$like, $like, $like, $like]];
        }
        if ($this->dbHasColumn($pdo, 'users', 'name')) {
            return ["({$alias}.name LIKE ? OR {$alias}.email LIKE ? OR e.numero_etudiant LIKE ?)", [$like, $like, $like]];
        }

        return ["({$alias}.email LIKE ? OR e.numero_etudiant LIKE ?)", [$like, $like]];
    }

    /**
     * Insert into `users` for centre schema (nom/prenom/password) or v2 (name/password_hash, optional school_id).
     *
     * @return int New user id
     */
    private function insertCentreUserAccount(
        PDO $pdo,
        string $email,
        string $passwordHash,
        string $displayNom,
        string $displayPrenom,
        string $telephone,
        string $role
    ): int {
        $cols = [];
        $vals = [];
        if ($this->dbHasColumn($pdo, 'users', 'school_id')) {
            $cols[] = 'school_id';
            $vals[] = null;
        }
        if ($this->dbHasColumn($pdo, 'users', 'nom') && $this->dbHasColumn($pdo, 'users', 'prenom')) {
            $cols[] = 'nom';
            $cols[] = 'prenom';
            $vals[] = $displayNom;
            $vals[] = $displayPrenom;
        } elseif ($this->dbHasColumn($pdo, 'users', 'name')) {
            $cols[] = 'name';
            $vals[] = trim($displayPrenom . ' ' . $displayNom);
        }
        $cols[] = 'email';
        $vals[] = $email;
        if ($this->dbHasColumn($pdo, 'users', 'password_hash')) {
            $cols[] = 'password_hash';
            $vals[] = $passwordHash;
        } elseif ($this->dbHasColumn($pdo, 'users', 'password')) {
            $cols[] = 'password';
            $vals[] = $passwordHash;
        } else {
            Response::error('Schéma users incompatible (mot de passe)', 500);
        }
        $cols[] = 'role';
        $vals[] = $role;
        if ($this->dbHasColumn($pdo, 'users', 'telephone')) {
            $cols[] = 'telephone';
            $vals[] = $telephone;
        }
        if ($this->dbHasColumn($pdo, 'users', 'status')) {
            $cols[] = 'status';
            $vals[] = 'active';
        }
        if ($this->dbHasColumn($pdo, 'users', 'created_at')) {
            $cols[] = 'created_at';
            $vals[] = date('Y-m-d H:i:s');
        }
        $ph = implode(', ', array_fill(0, count($vals), '?'));
        $sql = 'INSERT INTO users (' . implode(', ', $cols) . ') VALUES (' . $ph . ')';
        $ins = $pdo->prepare($sql);
        $ins->execute($vals);

        return (int) $pdo->lastInsertId();
    }

    private function enseignantIdFromUser(Request $request): int
    {
        $userId = (int) ($request->user->sub ?? 0);
        if ($userId <= 0) {
            Response::error('Non authentifié', 401);
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT id FROM enseignants WHERE user_id = ? LIMIT 1');
        $st->execute([$userId]);
        $id = (int) ($st->fetchColumn() ?: 0);
        if ($id <= 0) {
            try {
                if ($this->dbHasColumn($pdo, 'enseignants', 'contrat_type')) {
                    $ins = $pdo->prepare(
                        'INSERT INTO enseignants (user_id, specialite, salaire, contrat_type, created_at)
                         VALUES (?, NULL, 0, NULL, NOW())'
                    );
                } else {
                    $ins = $pdo->prepare(
                        'INSERT INTO enseignants (user_id, specialite, salaire, created_at)
                         VALUES (?, NULL, 0, NOW())'
                    );
                }
                $ins->execute([$userId]);
                $id = (int) $pdo->lastInsertId();
            } catch (\Throwable) {
                $id = 0;
            }
        }
        if ($id <= 0) {
            Response::error('Profil enseignant introuvable pour ce compte', 403);
        }

        return $id;
    }

    private function assertOwnGroup(PDO $pdo, int $ensId, int $groupeId): void
    {
        $st = $pdo->prepare('SELECT id FROM groupes WHERE id = ? AND enseignant_id = ? LIMIT 1');
        $st->execute([$groupeId, $ensId]);
        if (!$st->fetch()) {
            Response::error('Groupe introuvable', 404);
        }
    }

    private function assertOwnCourse(PDO $pdo, int $ensId, int $courseId): void
    {
        try {
            $st = $pdo->prepare('SELECT id FROM teacher_courses WHERE id = ? AND enseignant_id = ? LIMIT 1');
            $st->execute([$courseId, $ensId]);
            if (!$st->fetch()) {
                Response::error('Cours introuvable', 404);
            }
        } catch (\Throwable) {
            Response::error('Table teacher_courses absente — exécutez docs/sql/28_courses.sql', 503);
        }
    }

    private function assertStudentInOwnGroup(PDO $pdo, int $ensId, int $studentId): void
    {
        $st = $pdo->prepare(
            'SELECT e.id FROM etudiants e
             INNER JOIN groupes g ON g.id = e.groupe_id
             WHERE e.id = ? AND g.enseignant_id = ? LIMIT 1'
        );
        $st->execute([$studentId, $ensId]);
        if (!$st->fetch()) {
            Response::error('Étudiant introuvable dans vos groupes', 404);
        }
    }

    /**
     * @param mixed $raw
     * @return list<int>
     */
    private function sanitizeIntList(mixed $raw): array
    {
        if (!is_array($raw)) {
            return [];
        }
        $out = [];
        foreach ($raw as $v) {
            $n = (int) $v;
            if ($n > 0) {
                $out[] = $n;
            }
        }
        return array_values(array_unique($out));
    }

    private function generateBasicStudentNumber(PDO $pdo): string
    {
        $prefix = 'TP-' . date('Y') . '-';
        $st = $pdo->prepare('SELECT numero_etudiant FROM etudiants WHERE numero_etudiant LIKE ? ORDER BY id DESC LIMIT 1');
        $st->execute([$prefix . '%']);
        $last = (string) ($st->fetchColumn() ?: '');
        $next = 1;
        if ($last !== '') {
            $parts = explode('-', $last);
            $seq = (int) end($parts);
            $next = $seq + 1;
        }
        return $prefix . str_pad((string) $next, 4, '0', STR_PAD_LEFT);
    }

    private function ensureParentLink(
        PDO $pdo,
        int $studentId,
        string $parentName,
        string $parentEmail,
        string $parentPhone
    ): void {
        try {
            $st = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
            $st->execute([$parentEmail]);
            $row = $st->fetch();
            $parentUserId = $row ? (int) $row['id'] : 0;
            if ($parentUserId === 0) {
                $hash = password_hash(bin2hex(random_bytes(6)), PASSWORD_BCRYPT);
                $parts = preg_split('/\s+/', trim($parentName), 2) ?: [''];
                $prenom = $parts[0] ?? '';
                $nom = $parts[1] ?? '';
                $parentUserId = $this->insertCentreUserAccount(
                    $pdo,
                    $parentEmail,
                    $hash,
                    $nom !== '' ? $nom : 'Parent',
                    $prenom !== '' ? $prenom : 'ProfExcellent',
                    $parentPhone,
                    'parent'
                );
            }
            $link = $pdo->prepare(
                'INSERT IGNORE INTO parent_etudiant_links (parent_user_id, etudiant_id) VALUES (?, ?)'
            );
            $link->execute([$parentUserId, $studentId]);
        } catch (\Throwable) {
            // best-effort: parent_etudiant_links table is optional
        }
    }

    private function sendWelcomeEmail(string $to, string $fullName, string $tempPassword): void
    {
        $smtp = trim((string) ($_ENV['SMTP_HOST'] ?? ''));
        if ($smtp === '') {
            // No SMTP configured — fall back to PHP's mail() and ignore failures.
            $subject = 'Bienvenue sur ProfExcellent';
            $message = "Bonjour {$fullName},\n\n"
                . "Votre compte étudiant a été créé.\n"
                . "Email : {$to}\n"
                . "Mot de passe temporaire : {$tempPassword}\n\n"
                . "Connectez-vous puis changez ce mot de passe.";
            @mail($to, $subject, $message);
        }
        // Real SMTP / queued provider integration would live here.
    }

    private function nullableDate(mixed $v): ?string
    {
        if ($v === null) {
            return null;
        }
        $s = trim((string) $v);
        if ($s === '') {
            return null;
        }
        return preg_match('/^\d{4}-\d{2}-\d{2}$/', $s) ? $s : null;
    }

    /**
     * @return array{0: ?string, 1: ?string}
     */
    private function storeLessonFile(string $b64, string $originalName): array
    {
        $bin = base64_decode($b64, true);
        if ($bin === false || $bin === '') {
            Response::error('file_base64 invalide', 422);
        }
        $max = (int) (($_ENV['FILE_UPLOAD_MAX_MB'] ?? 10) * 1024 * 1024);
        if (strlen($bin) > $max) {
            Response::error('Fichier trop volumineux', 422);
        }
        $safe = preg_replace('/[^a-zA-Z0-9._-]/', '_', basename($originalName));
        $apiRoot = dirname(__DIR__, 2);
        $dir = $apiRoot . '/storage/uploads/teacher_lessons';
        if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
            Response::error('Impossible de créer le dossier de stockage', 500);
        }
        $name = bin2hex(random_bytes(12)) . '_' . $safe;
        $full = $dir . '/' . $name;
        file_put_contents($full, $bin);
        $mime = 'application/octet-stream';
        if (class_exists(\finfo::class)) {
            $fi = new \finfo(FILEINFO_MIME_TYPE);
            $mime = $fi->buffer($bin) ?: $mime;
        }

        return ['/storage/uploads/teacher_lessons/' . $name, $mime];
    }

    /**
     * @return list<int>
     */
    private function studentUserIdsForGroup(PDO $pdo, int $groupeId): array
    {
        $st = $pdo->prepare('SELECT user_id FROM etudiants WHERE groupe_id = ?');
        $st->execute([$groupeId]);
        $ids = [];
        foreach ($st->fetchAll() as $r) {
            $ids[] = (int) $r['user_id'];
        }

        return array_values(array_unique(array_filter($ids)));
    }

    /**
     * @param list<int> $studentUserIds
     * @return list<int>
     */
    private function parentUserIdsForStudents(PDO $pdo, array $studentUserIds): array
    {
        if ($studentUserIds === []) {
            return [];
        }
        try {
            $st = $pdo->prepare('SELECT id FROM etudiants WHERE user_id IN (' . implode(',', array_fill(0, count($studentUserIds), '?')) . ')');
            $st->execute($studentUserIds);
            $etIds = [];
            foreach ($st->fetchAll() as $r) {
                $etIds[] = (int) $r['id'];
            }
            if ($etIds === []) {
                return [];
            }
            $in = implode(',', array_fill(0, count($etIds), '?'));
            $st = $pdo->prepare("SELECT DISTINCT parent_user_id FROM parent_etudiant_links WHERE etudiant_id IN ({$in})");
            $st->execute($etIds);
            $out = [];
            foreach ($st->fetchAll() as $r) {
                $out[] = (int) $r['parent_user_id'];
            }

            return $out;
        } catch (\Throwable) {
            return [];
        }
    }

    /**
     * GET /api/teacher/messages/conversations
     *
     * @return never
     */
    public function teacherMessageConversations(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::success(['items' => []]);

            return;
        }
        $ensId = $this->enseignantIdFromUser($request);
        try {
            $nameExpr = $this->sqlUserFullNameExpr($pdo, 'eu');
            $sql = "SELECT tc.id,
                           tc.participant_id AS student_id,
                           {$nameExpr} AS student_name,
                           lm.content AS last_message,
                           lm.sent_at AS last_message_at,
                           (
                             SELECT COUNT(*) FROM teacher_messages tm
                             WHERE tm.conversation_id = tc.id
                               AND tm.sender_role = 'student'
                               AND tm.is_read = 0
                           ) AS unread_count
                    FROM teacher_conversations tc
                    INNER JOIN etudiants e ON e.id = tc.participant_id
                    INNER JOIN users eu ON eu.id = e.user_id
                    LEFT JOIN teacher_messages lm ON lm.id = (
                      SELECT tm2.id FROM teacher_messages tm2
                      WHERE tm2.conversation_id = tc.id
                      ORDER BY tm2.sent_at DESC, tm2.id DESC LIMIT 1
                    )
                    WHERE tc.teacher_id = ? AND tc.participant_role = 'student'
                    ORDER BY COALESCE(lm.sent_at, tc.created_at) DESC, tc.id DESC";
            $st = $pdo->prepare($sql);
            $st->execute([$ensId]);
            $items = [];
            foreach ($st->fetchAll() as $row) {
                $sentRaw = $row['last_message_at'] ?? null;
                $ts = $sentRaw !== null && $sentRaw !== '' ? strtotime((string) $sentRaw) : false;
                $items[] = [
                    'id' => (int) ($row['id'] ?? 0),
                    'student_id' => (int) ($row['student_id'] ?? 0),
                    'student_name' => trim((string) ($row['student_name'] ?? '')),
                    'last_message' => $row['last_message'] !== null ? (string) $row['last_message'] : '',
                    'last_message_at' => $ts ? date('c', $ts) : null,
                    'unread_count' => (int) ($row['unread_count'] ?? 0),
                ];
            }
            Response::success(['items' => $items]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    /**
     * POST /api/teacher/messages/{conversationId}
     *
     * @return never
     */
    public function teacherMessageSend(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $cid = (int) ($request->routeParams['conversationId'] ?? 0);
        if ($cid <= 0) {
            Response::error('Conversation invalide', 422);
        }
        $ensId = $this->enseignantIdFromUser($request);
        $userId = (int) ($request->user->sub ?? 0);
        $conv = $this->assertTeacherOwnsConversation($pdo, $cid, $ensId);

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
            $ins->execute([$cid, $userId, 'teacher', $content !== '' ? $content : ' ', $attachmentUrl]);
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
                'sender_role' => (string) ($row['sender_role'] ?? 'teacher'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishTeacherDmWsFromRow($pdo, $cid, $payload, $userId);
            $studentUserId = $this->participantStudentUserId($pdo, (int) ($conv['participant_id'] ?? 0));
            $teacherName = $this->teacherDisplayName($pdo, $userId);
            $preview = $this->dmPreviewFromPayload($payload);
            $this->notifyStudentNewMessage($studentUserId, $teacherName, $preview, $cid);
            Response::success($payload);
        } catch (\Throwable) {
            Response::error('Échec envoi', 503);
        }
    }

    /**
     * POST /api/teacher/messages/conversations — body: etudiant_id, first_message
     *
     * @return never
     */
    public function teacherMessageStartConversation(Request $request): void
    {
        $pdo = Database::pdo();
        if (!$this->teacherDmTablesExist($pdo)) {
            Response::error('Messagerie non configurée', 503);
        }
        $body = $request->json();
        $etudiantId = (int) ($body['etudiant_id'] ?? $body['student_id'] ?? 0);
        $first = trim((string) ($body['first_message'] ?? ''));
        if ($etudiantId <= 0 || $first === '') {
            Response::error('etudiant_id et first_message requis', 422);
        }
        $ensId = $this->enseignantIdFromUser($request);
        $userId = (int) ($request->user->sub ?? 0);
        if (!$this->teacherTeachesEtudiant($pdo, $ensId, $etudiantId)) {
            Response::error('Cet élève n\'est pas dans vos groupes', 403);
        }
        try {
            $pdo->beginTransaction();
            $find = $pdo->prepare(
                'SELECT id FROM teacher_conversations
                 WHERE teacher_id = ? AND participant_id = ? AND participant_role = \'student\'
                 LIMIT 1'
            );
            $find->execute([$ensId, $etudiantId]);
            $existing = $find->fetch();
            if ($existing) {
                $convId = (int) ($existing['id'] ?? 0);
            } else {
                $insC = $pdo->prepare(
                    'INSERT INTO teacher_conversations (teacher_id, participant_id, participant_role)
                     VALUES (?,?,\'student\')'
                );
                $insC->execute([$ensId, $etudiantId]);
                $convId = (int) $pdo->lastInsertId();
            }
            $insM = $pdo->prepare(
                'INSERT INTO teacher_messages (conversation_id, sender_id, sender_role, content, is_read)
                 VALUES (?,?,?,?,0)'
            );
            $insM->execute([$convId, $userId, 'teacher', $first]);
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
                'sender_role' => (string) ($row['sender_role'] ?? 'teacher'),
                'content' => (string) ($row['content'] ?? ''),
                'attachment_url' => $row['attachment_url'] !== null ? (string) $row['attachment_url'] : null,
                'sent_at' => $sts ? date('c', $sts) : null,
                'is_read' => (int) ($row['is_read'] ?? 0) === 1,
            ];
            $this->publishTeacherDmWsFromRow($pdo, $convId, $msgPayload, $userId);
            $studentUserId = $this->participantStudentUserId($pdo, $etudiantId);
            $teacherName = $this->teacherDisplayName($pdo, $userId);
            $preview = $this->dmPreviewFromPayload($msgPayload);
            $this->notifyStudentNewMessage($studentUserId, $teacherName, $preview, $convId);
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
    private function assertTeacherOwnsConversation(PDO $pdo, int $conversationId, int $enseignantId): array
    {
        $st = $pdo->prepare(
            'SELECT * FROM teacher_conversations WHERE id = ? AND teacher_id = ? LIMIT 1'
        );
        $st->execute([$conversationId, $enseignantId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Conversation introuvable', 404);
        }

        return $row;
    }

    private function teacherTeachesEtudiant(PDO $pdo, int $enseignantId, int $etudiantId): bool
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

    private function participantStudentUserId(PDO $pdo, int $etudiantId): int
    {
        try {
            $st = $pdo->prepare('SELECT user_id FROM etudiants WHERE id = ? LIMIT 1');
            $st->execute([$etudiantId]);
            $uid = (int) ($st->fetchColumn() ?: 0);

            return $uid;
        } catch (\Throwable) {
            return 0;
        }
    }

    private function teacherDisplayName(PDO $pdo, int $userId): string
    {
        try {
            $nameExpr = $this->sqlUserFullNameExpr($pdo, 'u');
            $st = $pdo->prepare("SELECT {$nameExpr} AS dn FROM users u WHERE u.id = ? LIMIT 1");
            $st->execute([$userId]);
            $r = $st->fetch();
            if (!$r) {
                return 'Teacher';
            }
            $dn = trim((string) ($r['dn'] ?? ''));

            return $dn !== '' ? $dn : 'Teacher';
        } catch (\Throwable) {
            return 'Teacher';
        }
    }

    /**
     * @param array<string, mixed> $payload id, sender_role, content, attachment_url?, sent_at, is_read
     */
    private function dmPreviewFromPayload(array $payload): string
    {
        $t = trim((string) ($payload['content'] ?? ''));
        $a = trim((string) ($payload['attachment_url'] ?? ''));
        if ($t !== '' && $t !== ' ') {
            return mb_strlen($t) > 160 ? mb_substr($t, 0, 157) . '...' : $t;
        }
        if ($a !== '') {
            return '[Attachment]';
        }

        return 'Message';
    }

    /**
     * @param array<string, mixed> $restPayload
     */
    private function publishTeacherDmWsFromRow(
        PDO $pdo,
        int $conversationId,
        array $restPayload,
        int $senderUserId
    ): void {
        $streamKey = 'conv_' . $conversationId;
        $name = $this->teacherDisplayName($pdo, $senderUserId);
        $text = (string) ($restPayload['content'] ?? '');
        $attach = $restPayload['attachment_url'] ?? null;
        if ($attach !== null && $attach !== '') {
            $text = trim($text);
            $text = $text !== '' ? ($text . "\n" . (string) $attach) : (string) $attach;
        }
        $sentAtStr = (string) ($restPayload['sent_at'] ?? '');
        $ts = $sentAtStr !== '' ? strtotime($sentAtStr) : time();
        LiveChatRedisPublisher::publishChatMessage($streamKey, [
            'id' => (string) ($restPayload['id'] ?? ''),
            'user_id' => $senderUserId,
            'username' => $name,
            'avatar' => '',
            'message' => $text,
            'timestamp' => $ts,
            'role' => 'teacher',
            'db_id' => (int) ($restPayload['id'] ?? 0),
            'sender_role' => 'teacher',
        ]);
    }

    private function notifyStudentNewMessage(int $studentUserId, string $senderName, string $preview, int $conversationId): void
    {
        if ($studentUserId < 1) {
            return;
        }
        $this->sendFcmToUsers(
            [$studentUserId],
            $senderName,
            mb_strlen($preview) > 120 ? mb_substr($preview, 0, 117) . '...' : $preview,
            [
                'type' => 'new_message',
                'conversation_id' => (string) $conversationId,
                'sender_name' => $senderName,
                'preview' => $preview,
            ]
        );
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
     * @param list<int> $userIds
     * @param array<string, string> $data
     */
    private function sendFcmToUsers(array $userIds, string $title, string $body, array $data = []): void
    {
        $serverKey = $_ENV['FCM_SERVER_KEY'] ?? '';
        if ($serverKey === '' || $userIds === []) {
            return;
        }
        try {
            $pdo = Database::pdo();
            $in = implode(',', array_fill(0, count($userIds), '?'));
            $st = $pdo->prepare("SELECT token FROM user_fcm_tokens WHERE user_id IN ({$in})");
            $st->execute($userIds);
            $tokens = array_values(array_filter(array_map(static fn ($r) => (string) ($r['token'] ?? ''), $st->fetchAll())));
            if ($tokens === []) {
                return;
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
        } catch (\Throwable) {
            // best-effort
        }
    }

    /* ================= Teacher web panel: meta, profile, salaries ========= */

    public function metaNiveaux(Request $request): void
    {
        $this->enseignantIdFromUser($request);
        try {
            $pdo = Database::pdo();
            $st = $pdo->query('SELECT id, nom_fr AS nom FROM niveaux_scolaires ORDER BY id ASC');
            Response::success(['items' => $st ? $st->fetchAll() : []]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function metaMatieres(Request $request): void
    {
        $this->enseignantIdFromUser($request);
        try {
            $pdo = Database::pdo();
            $st = $pdo->query('SELECT id, nom FROM matieres ORDER BY nom ASC');
            Response::success(['items' => $st ? $st->fetchAll() : []]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function teacherProfileShow(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        $nameExpr = $this->sqlUserFullNameExpr($pdo, 'u');
        $st = $pdo->prepare(
            "SELECT u.id AS user_id, u.email, e.id AS enseignant_id, {$nameExpr} AS profile_name
             FROM enseignants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.id = ? LIMIT 1"
        );
        $st->execute([$ensId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Profil introuvable', 404);
        }
        $tel = '';
        try {
            if ($this->dbHasColumn($pdo, 'users', 'telephone')) {
                $ts = $pdo->prepare('SELECT telephone FROM users WHERE id = ? LIMIT 1');
                $ts->execute([(int) ($row['user_id'] ?? 0)]);
                $tr = $ts->fetch();
                if ($tr && isset($tr['telephone'])) {
                    $tel = (string) $tr['telephone'];
                }
            }
        } catch (\Throwable) {
        }
        $full = trim((string) ($row['profile_name'] ?? ''));
        $parts = preg_split('/\s+/', $full, 2) ?: [''];
        $prenom = $parts[0] ?? '';
        $nom = $parts[1] ?? '';
        $ext = [
            'niveau_label' => null,
            'matiere_label' => null,
            'adresse' => null,
            'ville' => null,
            'photo_url' => null,
        ];
        try {
            $p = $pdo->prepare('SELECT niveau_label, matiere_label, adresse, ville, photo_url FROM teacher_panel_profiles WHERE enseignant_id = ? LIMIT 1');
            $p->execute([$ensId]);
            $x = $p->fetch();
            if ($x) {
                $ext['niveau_label'] = $x['niveau_label'];
                $ext['matiere_label'] = $x['matiere_label'];
                $ext['adresse'] = $x['adresse'];
                $ext['ville'] = $x['ville'];
                $ext['photo_url'] = $x['photo_url'];
            }
        } catch (\Throwable) {
        }
        Response::success([
            'user_id' => (int) ($row['user_id'] ?? 0),
            'enseignant_id' => (int) ($row['enseignant_id'] ?? 0),
            'prenom' => $prenom,
            'nom' => $nom,
            'email' => (string) ($row['email'] ?? ''),
            'telephone' => $tel,
        ] + $ext);
    }

    public function teacherProfileUpdate(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $userId = (int) ($request->user->sub ?? 0);
        $body = $request->json();
        $pdo = Database::pdo();
        if (isset($body['prenom']) || isset($body['nom'])) {
            $prenom = trim((string) ($body['prenom'] ?? ''));
            $nom = trim((string) ($body['nom'] ?? ''));
            $name = trim($prenom . ' ' . $nom);
            if ($name !== '') {
                $pdo->prepare('UPDATE users SET name = ? WHERE id = ?')->execute([$name, $userId]);
            }
        }
        if (isset($body['email'])) {
            $email = strtolower(trim((string) $body['email']));
            if ($email !== '' && filter_var($email, FILTER_VALIDATE_EMAIL)) {
                $pdo->prepare('UPDATE users SET email = ? WHERE id = ?')->execute([$email, $userId]);
            }
        }
        if (isset($body['telephone'])) {
            $pdo->prepare('UPDATE users SET telephone = ? WHERE id = ?')->execute([trim((string) $body['telephone']), $userId]);
        }
        try {
            $ins = $pdo->prepare(
                'INSERT INTO teacher_panel_profiles (enseignant_id, niveau_label, matiere_label, adresse, ville, photo_url)
                 VALUES (?,?,?,?,?,?)
                 ON DUPLICATE KEY UPDATE
                   niveau_label = VALUES(niveau_label),
                   matiere_label = VALUES(matiere_label),
                   adresse = VALUES(adresse),
                   ville = VALUES(ville),
                   photo_url = VALUES(photo_url)'
            );
            $ins->execute([
                $ensId,
                isset($body['niveau_label']) ? trim((string) $body['niveau_label']) : null,
                isset($body['matiere_label']) ? trim((string) $body['matiere_label']) : null,
                isset($body['adresse']) ? trim((string) $body['adresse']) : null,
                isset($body['ville']) ? trim((string) $body['ville']) : null,
                isset($body['photo_url']) ? trim((string) $body['photo_url']) : null,
            ]);
        } catch (\Throwable) {
            Response::error('Table teacher_panel_profiles absente — exécutez docs/sql/35_teacher_panel_profiles.sql', 503);
        }
        Response::success(['updated' => true]);
    }

    public function teacherPasswordUpdate(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $body = $request->json();
        Validator::failIfAny(Validator::validate($body, [
            'current_password' => 'required|min:1',
            'new_password' => 'required|min:8',
        ]));
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT password_hash FROM users WHERE id = ? LIMIT 1');
        $st->execute([$userId]);
        $u = $st->fetch();
        if (!$u || !password_verify((string) $body['current_password'], (string) ($u['password_hash'] ?? ''))) {
            Response::error('Mot de passe actuel incorrect', 422);
        }
        if ((string) $body['new_password'] !== (string) ($body['new_password_confirm'] ?? $body['new_password'])) {
            Response::error('Confirmation du mot de passe incorrecte', 422);
        }
        $hash = password_hash((string) $body['new_password'], PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')->execute([$hash, $userId]);
        Response::success(['updated' => true]);
    }

    public function teacherRegistrationRequest(Request $request): void
    {
        $pdo = Database::pdo();
        $body = $request->json();
        $teacherId = (int) ($request->user->sub ?? 0);
        if ($teacherId <= 0) {
            Response::error('Non authentifié', 401);
        }
        if (strtolower((string) ($request->user->role ?? '')) !== 'prof') {
            Response::error('Forbidden', 403);
        }

        $stmt = $pdo->prepare(
            'UPDATE users SET
                status = "pending_approval",
                updated_at = NOW()
             WHERE id = ?'
        );
        $stmt->execute([$teacherId]);

        Response::success(['message' => 'Demande envoyée avec succès']);
    }

    public function teacherSalariesIndex(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        $curMonth = date('Y-m');
        try {
            $st = $pdo->prepare(
                'SELECT * FROM teacher_salary_entries WHERE teacher_id = ? ORDER BY mois DESC, id DESC'
            );
            $st->execute([$ensId]);
            $rows = $st->fetchAll() ?: [];
        } catch (\Throwable) {
            Response::error('Table teacher_salary_entries absente — exécutez docs/sql/34_salaries.sql', 503);
        }
        $byMonth = [];
        foreach ($rows as $r) {
            $m = (string) ($r['mois'] ?? '');
            if ($m === '') {
                continue;
            }
            if (!isset($byMonth[$m])) {
                $byMonth[$m] = [
                    'mois' => $m,
                    'total_brut' => 0.0,
                    'benefice_prof' => 0.0,
                    'benefice_plateforme' => 0.0,
                    'statut' => 'pending',
                    'entries' => [],
                ];
            }
            $br = (float) ($r['prix_brut'] ?? 0);
            $bp = (float) ($r['benefice_prof'] ?? 0);
            $plat = (float) ($r['benefice_plateforme'] ?? ($br - $bp));
            $byMonth[$m]['total_brut'] += $br;
            $byMonth[$m]['benefice_prof'] += $bp;
            $byMonth[$m]['benefice_plateforme'] += $plat;
            $byMonth[$m]['entries'][] = [
                'id' => (int) ($r['id'] ?? 0),
                'student_name' => (string) ($r['student_name'] ?? ''),
                'prix_brut' => $br,
                'nombre_sessions' => (int) ($r['nombre_sessions'] ?? 1),
                'benefice_prof' => $bp,
                'benefice_plateforme' => $plat,
                'statut' => (string) ($r['statut'] ?? 'pending'),
            ];
            if (($r['statut'] ?? '') === 'paid') {
                $byMonth[$m]['statut'] = 'paid';
            }
        }
        $current = $byMonth[$curMonth] ?? [
            'mois' => $curMonth,
            'total_brut' => 0.0,
            'benefice_prof' => 0.0,
            'benefice_plateforme' => 0.0,
            'statut' => 'pending',
            'entries' => [],
        ];
        $history = [];
        foreach ($byMonth as $m => $agg) {
            if ($m === $curMonth) {
                continue;
            }
            $history[] = [
                'mois' => $m,
                'total_brut' => round($agg['total_brut'], 2),
                'benefice_prof' => round($agg['benefice_prof'], 2),
                'statut' => $agg['statut'],
            ];
        }
        usort($history, static fn ($a, $b) => strcmp((string) $b['mois'], (string) $a['mois']));
        Response::success([
            'current_month' => [
                'mois' => $curMonth,
                'total_brut' => round($current['total_brut'], 2),
                'benefice_prof' => round($current['benefice_prof'], 2),
                'benefice_plateforme' => round($current['benefice_plateforme'], 2),
                'statut' => $current['statut'],
                'entries' => $current['entries'],
            ],
            'history' => $history,
        ]);
    }

    private function ensureCentreAdminRole(Request $request): void
    {
        $r = strtolower((string) ($request->user->role ?? ''));
        if ($r !== 'admin') {
            Response::error('Forbidden', 403);
        }
    }

    public function adminTeacherRequestsIndex(Request $request): void
    {
        $this->ensureCentreAdminRole($request);
        $pdo = Database::pdo();
        try {
            $st = $pdo->query(
                'SELECT r.id, r.user_id, r.status, r.created_at, r.payload,
                        u.email, u.name
                 FROM teacher_registration_requests r
                 INNER JOIN users u ON u.id = r.user_id
                 ORDER BY r.id DESC LIMIT 200'
            );
            Response::success(['items' => $st ? $st->fetchAll() : []]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function adminSalariesIndex(Request $request): void
    {
        $this->ensureCentreAdminRole($request);
        $pdo = Database::pdo();
        try {
            $st = $pdo->query(
                'SELECT s.*, u.email AS teacher_email, u.name AS teacher_name
                 FROM teacher_salary_entries s
                 INNER JOIN enseignants e ON e.id = s.teacher_id
                 INNER JOIN users u ON u.id = e.user_id
                 ORDER BY s.mois DESC, s.id DESC LIMIT 500'
            );
            Response::success(['items' => $st ? $st->fetchAll() : []]);
        } catch (\Throwable) {
            Response::success(['items' => []]);
        }
    }

    public function adminSalariesStore(Request $request): void
    {
        $this->ensureCentreAdminRole($request);
        $body = $request->json();
        Validator::failIfAny(Validator::validate($body, [
            'teacher_id' => 'required|int',
            'student_name' => 'required|min:1',
            'prix_brut' => 'required',
            'benefice_prof' => 'required',
            'mois' => 'required|min:7',
        ]));
        $tid = (int) $body['teacher_id'];
        $brut = round((float) $body['prix_brut'], 2);
        $bprof = round((float) $body['benefice_prof'], 2);
        $plat = round($brut - $bprof, 2);
        $sessions = max(1, (int) ($body['nombre_sessions'] ?? 1));
        $pdo = Database::pdo();
        try {
            $st = $pdo->prepare(
                'INSERT INTO teacher_salary_entries
                 (teacher_id, student_id, student_name, prix_brut, nombre_sessions, benefice_prof, benefice_plateforme, mois, statut)
                 VALUES (?,?,?,?,?,?,?,?,\'pending\')'
            );
            $st->execute([
                $tid,
                (int) ($body['student_id'] ?? 0),
                trim((string) $body['student_name']),
                $brut,
                $sessions,
                $bprof,
                $plat,
                trim((string) $body['mois']),
            ]);
            Response::success(['id' => (int) $pdo->lastInsertId()], 201);
        } catch (\Throwable) {
            Response::error('Impossible d‘ajouter la ligne', 503);
        }
    }

    public function adminSalariesPay(Request $request): void
    {
        $this->ensureCentreAdminRole($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $pdo = Database::pdo();
        $pdo->prepare('UPDATE teacher_salary_entries SET statut = \'paid\' WHERE id = ?')->execute([$id]);
        Response::success(['paid' => true]);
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
