<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class EnseignantController
{
    public function index(Request $request): void
    {
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($request->query['search'] ?? ''));

        $pdo = Database::pdo();
        $where = ['1=1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(CONCAT(u.nom, " ", u.prenom) LIKE ? OR u.email LIKE ? OR e.specialite LIKE ? OR CAST(e.id AS CHAR) LIKE ?)';
            $s = '%' . $search . '%';
            $params[] = $s;
            $params[] = $s;
            $params[] = $s;
            $params[] = $s;
        }
        $whereSql = implode(' AND ', $where);

        $countSt = $pdo->prepare(
            "SELECT COUNT(*) FROM enseignants e INNER JOIN users u ON u.id = e.user_id WHERE {$whereSql}"
        );
        $countSt->execute($params);
        $total = (int) $countSt->fetchColumn();

        $listSt = $pdo->prepare(
            "SELECT
                e.id, e.specialite, e.salaire, e.contrat_type,
                u.nom, u.prenom, u.email, u.telephone, u.photo, u.status
             FROM enseignants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE {$whereSql}
             ORDER BY e.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $listSt->execute($params);
        $items = $listSt->fetchAll();

        foreach ($items as &$row) {
            $m = $pdo->prepare(
                'SELECT m.id, m.nom, em.niveau_id
                 FROM enseignant_matieres em
                 INNER JOIN matieres m ON m.id = em.matiere_id
                 WHERE em.enseignant_id = ?
                 ORDER BY m.nom ASC'
            );
            $m->execute([(int) $row['id']]);
            $row['matieres'] = $m->fetchAll();
        }

        $lastPage = max(1, (int) ceil($total / $perPage));
        Response::successList($items, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
        ]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT e.*, u.nom, u.prenom, u.email, u.telephone, u.photo, u.status
             FROM enseignants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.id = ?
             LIMIT 1'
        );
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Enseignant introuvable', 404);
        }
        $m = $pdo->prepare(
            'SELECT em.matiere_id, m.nom AS matiere_nom, em.niveau_id, n.nom_fr AS niveau_nom
             FROM enseignant_matieres em
             INNER JOIN matieres m ON m.id = em.matiere_id
             INNER JOIN niveaux_scolaires n ON n.id = em.niveau_id
             WHERE em.enseignant_id = ?
             ORDER BY n.ordre ASC, m.nom ASC'
        );
        $m->execute([$id]);
        Response::success([
            'enseignant' => $row,
            'assignations' => $m->fetchAll(),
        ]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'telephone' => 'required|min:8',
            'email' => 'required|email',
        ]);
        Validator::failIfAny($errors);

        $salaire = isset($body['salaire']) ? (float) $body['salaire'] : 0.0;
        $contrat = trim((string) ($body['contrat_type'] ?? ''));
        $salaireMode = strtolower(trim((string) ($body['salaire_mode'] ?? 'mensuel')));
        if (!in_array($salaireMode, ['mensuel', 'horaire'], true)) {
            $salaireMode = 'mensuel';
        }

        $pdo = Database::pdo();
        $pdo->beginTransaction();
        try {
            [$nom, $prenom] = $this->resolveNomPrenom($body);
            $fullName = trim($nom . ' ' . $prenom);
            if (mb_strlen($fullName) < 2) {
                Response::error('Validation failed', 422, [
                    'nom' => ['nom et prénom requis (au moins 2 caractères)'],
                ]);
            }
            $email = strtolower(trim((string) $body['email']));
            $exists = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
            $exists->execute([$email]);
            if ($exists->fetch()) {
                Response::error('Email déjà utilisé', 409);
            }

            $pass = password_hash(bin2hex(random_bytes(8)), PASSWORD_BCRYPT);
            $u = $pdo->prepare(
                'INSERT INTO users (nom, prenom, email, password, role, telephone, photo, status, created_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())'
            );
            $u->execute([
                $nom,
                $prenom,
                $email,
                $pass,
                'prof',
                trim((string) $body['telephone']),
                (string) ($body['photo'] ?? null),
                'active',
            ]);
            $userId = (int) $pdo->lastInsertId();

            $ens = $pdo->prepare(
                'INSERT INTO enseignants (user_id, specialite, salaire, salaire_mode, contrat_type, created_at)
                 VALUES (?, ?, ?, ?, ?, NOW())'
            );
            $ens->execute([
                $userId,
                trim((string) ($body['specialite'] ?? '')),
                $salaire,
                $salaireMode,
                $contrat,
            ]);
            $enseignantId = (int) $pdo->lastInsertId();

            $this->syncMatieresAssignments($pdo, $enseignantId, $body);
            $pdo->commit();
            Response::success(['id' => $enseignantId, 'user_id' => $userId], 201);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de créer l’enseignant', 500);
        }
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'telephone' => 'required|min:8',
            'email' => 'required|email',
        ]);
        Validator::failIfAny($errors);
        $salaireMode = strtolower(trim((string) ($body['salaire_mode'] ?? 'mensuel')));
        if (!in_array($salaireMode, ['mensuel', 'horaire'], true)) {
            $salaireMode = 'mensuel';
        }

        $pdo = Database::pdo();
        $pdo->beginTransaction();
        try {
            $cur = $pdo->prepare('SELECT user_id FROM enseignants WHERE id = ? LIMIT 1');
            $cur->execute([$id]);
            $row = $cur->fetch();
            if (!$row) {
                Response::error('Enseignant introuvable', 404);
            }
            $userId = (int) $row['user_id'];
            [$nom, $prenom] = $this->resolveNomPrenom($body);
            $fullName = trim($nom . ' ' . $prenom);
            if (mb_strlen($fullName) < 2) {
                Response::error('Validation failed', 422, [
                    'nom' => ['nom et prénom requis (au moins 2 caractères)'],
                ]);
            }

            $email = strtolower(trim((string) $body['email']));
            $exists = $pdo->prepare('SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1');
            $exists->execute([$email, $userId]);
            if ($exists->fetch()) {
                Response::error('Email déjà utilisé', 409);
            }

            $u = $pdo->prepare(
                'UPDATE users SET nom = ?, prenom = ?, email = ?, telephone = ?, photo = ? WHERE id = ?'
            );
            $u->execute([
                $nom,
                $prenom,
                $email,
                trim((string) $body['telephone']),
                (string) ($body['photo'] ?? null),
                $userId,
            ]);

            $ens = $pdo->prepare(
                'UPDATE enseignants SET specialite = ?, salaire = ?, salaire_mode = ?, contrat_type = ? WHERE id = ?'
            );
            $ens->execute([
                trim((string) ($body['specialite'] ?? '')),
                isset($body['salaire']) ? (float) $body['salaire'] : 0.0,
                $salaireMode,
                trim((string) ($body['contrat_type'] ?? '')),
                $id,
            ]);
            $this->syncMatieresAssignments($pdo, $id, $body);
            $pdo->commit();
            Response::success(['updated' => true]);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de mettre à jour l’enseignant', 500);
        }
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT user_id FROM enseignants WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Enseignant introuvable', 404);
        }
        $pdo->prepare('DELETE FROM enseignants WHERE id = ?')->execute([$id]);
        $pdo->prepare('UPDATE users SET status = ? WHERE id = ?')->execute(['inactive', (int) $row['user_id']]);
        Response::success(['deleted' => true]);
    }

    public function assignMatieres(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $pdo = Database::pdo();
        if (array_key_exists('assignation_rows', $body)) {
            $rows = $body['assignation_rows'];
            $this->syncAssignmentsFromRows($pdo, $id, is_array($rows) ? $rows : []);
            Response::success(['assigned' => true]);

            return;
        }
        $matiereIds = $this->ids($body['matiere_ids'] ?? []);
        $niveauIds = $this->ids($body['niveau_ids'] ?? []);
        if ($matiereIds === [] || $niveauIds === []) {
            Response::error('matiere_ids et niveau_ids requis', 422);
        }
        $this->syncAssignmentsLegacy($pdo, $id, $matiereIds, $niveauIds);
        Response::success(['assigned' => true]);
    }

    public function removeMatiere(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $matiereId = (int) ($request->routeParams['matiere_id'] ?? 0);
        $pdo = Database::pdo();
        $pdo->prepare(
            'DELETE FROM enseignant_matieres WHERE enseignant_id = ? AND matiere_id = ?'
        )->execute([$id, $matiereId]);
        Response::success(['deleted' => true]);
    }

    public function etudiants(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT DISTINCT e.id, e.numero_etudiant, u.nom, u.prenom, u.telephone, e.status
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             INNER JOIN groupes g ON g.id = e.groupe_id
             WHERE g.enseignant_id = ?
             ORDER BY u.nom ASC, u.prenom ASC'
        );
        $st->execute([$id]);
        Response::success(['etudiants' => $st->fetchAll()]);
    }

    public function planning(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $start = trim((string) ($request->query['week_start'] ?? ''));
        if ($start === '') {
            $start = date('Y-m-d', strtotime('monday this week'));
        }
        $end = date('Y-m-d', strtotime($start . ' +6 days'));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.*, g.nom AS groupe_nom, m.nom AS matiere_nom
             FROM seances s
             LEFT JOIN groupes g ON g.id = s.groupe_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE s.enseignant_id = ? AND s.date BETWEEN ? AND ?
             ORDER BY s.date ASC, s.heure_debut ASC'
        );
        $st->execute([$id, $start, $end]);
        Response::success(['week_start' => $start, 'week_end' => $end, 'seances' => $st->fetchAll()]);
    }

    /**
     * @param array<string, mixed> $body
     */
    private function syncMatieresAssignments(\PDO $pdo, int $enseignantId, array $body): void
    {
        if (array_key_exists('assignation_rows', $body)) {
            $rows = $body['assignation_rows'];
            $this->syncAssignmentsFromRows($pdo, $enseignantId, is_array($rows) ? $rows : []);

            return;
        }
        $this->syncAssignmentsLegacy(
            $pdo,
            $enseignantId,
            $this->ids($body['matiere_ids'] ?? []),
            $this->ids($body['niveau_ids'] ?? []),
        );
    }

    /**
     * @param list<mixed> $rows
     */
    private function syncAssignmentsFromRows(\PDO $pdo, int $enseignantId, array $rows): void
    {
        $pdo->prepare('DELETE FROM enseignant_matieres WHERE enseignant_id = ?')->execute([$enseignantId]);
        $ins = $pdo->prepare(
            'INSERT IGNORE INTO enseignant_matieres (enseignant_id, matiere_id, niveau_id) VALUES (?, ?, ?)'
        );
        foreach ($rows as $row) {
            if (!is_array($row)) {
                continue;
            }
            $nid = (int) ($row['niveau_id'] ?? 0);
            if ($nid < 1) {
                continue;
            }
            foreach ($this->ids($row['matiere_ids'] ?? []) as $mid) {
                $ins->execute([$enseignantId, $mid, $nid]);
            }
        }
    }

    /**
     * @param list<int> $matiereIds
     * @param list<int> $niveauIds
     */
    private function syncAssignmentsLegacy(\PDO $pdo, int $enseignantId, array $matiereIds, array $niveauIds): void
    {
        $pdo->prepare('DELETE FROM enseignant_matieres WHERE enseignant_id = ?')->execute([$enseignantId]);
        if ($matiereIds === [] || $niveauIds === []) {
            return;
        }
        $ins = $pdo->prepare(
            'INSERT IGNORE INTO enseignant_matieres (enseignant_id, matiere_id, niveau_id) VALUES (?, ?, ?)'
        );
        foreach ($matiereIds as $m) {
            foreach ($niveauIds as $n) {
                $ins->execute([$enseignantId, $m, $n]);
            }
        }
    }

    /**
     * @param array<string, mixed> $body
     * @return array{0:string,1:string}
     */
    private function resolveNomPrenom(array $body): array
    {
        $nom = trim((string) ($body['nom'] ?? ''));
        $prenom = trim((string) ($body['prenom'] ?? ''));
        if ($nom !== '' || $prenom !== '') {
            if ($nom === '') {
                $nom = $prenom;
            }
            if ($prenom === '') {
                $prenom = $nom;
            }

            return [$nom, $prenom];
        }

        return $this->splitName(trim((string) ($body['nom_prenom'] ?? '')));
    }

    /**
     * @param mixed $value
     * @return list<int>
     */
    private function ids(mixed $value): array
    {
        if (!is_array($value)) {
            return [];
        }
        $out = [];
        foreach ($value as $v) {
            $i = (int) $v;
            if ($i > 0) {
                $out[] = $i;
            }
        }
        return array_values(array_unique($out));
    }

    /**
     * @return array{0:string,1:string}
     */
    private function splitName(string $full): array
    {
        $parts = preg_split('/\s+/', trim($full)) ?: [];
        $nom = trim((string) array_shift($parts));
        $prenom = trim(implode(' ', $parts));
        if ($prenom === '') {
            $prenom = $nom;
        }
        return [$nom, $prenom];
    }
}
