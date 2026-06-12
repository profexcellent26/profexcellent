<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class PackController
{
    private static bool $schemaEnsured = false;

    private function ensureSchema(\PDO $pdo): void
    {
        if (self::$schemaEnsured) {
            return;
        }
        self::$schemaEnsured = true;
        foreach ([
            'ALTER TABLE packs ADD COLUMN plan_type VARCHAR(32) NOT NULL DEFAULT \'monthly\'',
            'ALTER TABLE packs ADD COLUMN duration_days INT NOT NULL DEFAULT 30',
            'ALTER TABLE packs ADD COLUMN course_limit INT NULL DEFAULT NULL',
            'ALTER TABLE packs ADD COLUMN description_delta LONGTEXT NULL',
            'ALTER TABLE packs ADD COLUMN features_json TEXT NULL',
            'ALTER TABLE packs ADD COLUMN is_active TINYINT(1) NOT NULL DEFAULT 1',
            'ALTER TABLE packs ADD COLUMN is_featured TINYINT(1) NOT NULL DEFAULT 0',
            'ALTER TABLE packs ADD COLUMN formation_cadre_id INT NULL DEFAULT NULL',
            'ALTER TABLE packs ADD COLUMN deleted_at DATETIME NULL DEFAULT NULL',
            'CREATE TABLE IF NOT EXISTS pack_formations (
                pack_id INT NOT NULL,
                formation_id INT NOT NULL,
                PRIMARY KEY (pack_id, formation_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4',
            'CREATE TABLE IF NOT EXISTS pack_reservations (
                id INT AUTO_INCREMENT PRIMARY KEY,
                pack_id INT NOT NULL,
                etudiant_id INT NOT NULL,
                statut VARCHAR(32) NOT NULL DEFAULT \'en_attente\',
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_pack_reservations_pack (pack_id),
                INDEX idx_pack_reservations_etudiant (etudiant_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4',
        ] as $sql) {
            try {
                $pdo->exec($sql);
            } catch (\Throwable) {
            }
        }
        try {
            $pdo->exec('ALTER TABLE centre_parametres ADD COLUMN plans_publish_base TINYINT(1) NOT NULL DEFAULT 0');
        } catch (\Throwable) {
        }
    }

    public function getSettingsBase(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $v = 0;
        try {
            $v = (int) ($pdo->query('SELECT plans_publish_base FROM centre_parametres ORDER BY id DESC LIMIT 1')->fetchColumn() ?: 0);
        } catch (\Throwable) {
        }
        Response::success(['publish_base' => $v === 1]);
    }

    public function updateSettingsBase(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $body = $request->json();
        $on = !empty($body['publish_base']);
        $id = (int) ($pdo->query('SELECT id FROM centre_parametres ORDER BY id DESC LIMIT 1')->fetchColumn() ?: 0);
        if ($id <= 0) {
            Response::error('Paramètres centre introuvables', 404);
            return;
        }
        try {
            $pdo->prepare('UPDATE centre_parametres SET plans_publish_base = ? WHERE id = ?')->execute([$on ? 1 : 0, $id]);
        } catch (\Throwable) {
            Response::error('Impossible de mettre à jour le paramètre', 500);
            return;
        }
        Response::success(['publish_base' => $on]);
    }

    public function trashStats(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        try {
            $n = (int) $pdo->query('SELECT COUNT(*) FROM packs WHERE deleted_at IS NOT NULL')->fetchColumn();
        } catch (\Throwable) {
            $n = 0;
        }
        Response::success(['trash_count' => $n]);
    }

    public function restore(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->prepare('UPDATE packs SET deleted_at = NULL WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Pack introuvable', 404);
        }
        Response::success(['restored' => true]);
    }

    public function index(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $g = trim((string) ($request->query['niveau_group'] ?? ''));
        $categorie = trim((string) ($request->query['categorie'] ?? ''));
        $excludeCategorie = trim((string) ($request->query['exclude_categorie'] ?? ''));
        $withTrashed = !empty($request->query['trashed']);
        $params = [];
        $where = $withTrashed ? 'WHERE p.deleted_at IS NOT NULL' : 'WHERE p.deleted_at IS NULL';
        if ($g !== '') {
            $where .= ' AND p.niveau_group = ?';
            $params[] = $g;
        }
        if ($categorie !== '') {
            $where .= ' AND p.categorie = ?';
            $params[] = $categorie;
        }
        if ($excludeCategorie !== '') {
            $where .= ' AND (p.categorie IS NULL OR p.categorie <> ?)';
            $params[] = $excludeCategorie;
        }
        $st = $pdo->prepare(
            'SELECT
                p.*,
                (SELECT COUNT(*) FROM pack_formations pf WHERE pf.pack_id = p.id) AS formations_count,
                (SELECT COUNT(*) FROM etudiants e WHERE e.pack_id = p.id) AS etudiants_count
             FROM packs p ' . $where . '
             ORDER BY p.niveau_group ASC, p.nom ASC'
        );
        $st->execute($params);
        $rows = $st->fetchAll();
        foreach ($rows as &$r) {
            $r['public_code'] = sprintf('PE-%08d', (int) $r['id']);
            if (!empty($r['features_json']) && is_string($r['features_json'])) {
                $dec = json_decode($r['features_json'], true);
                $r['features'] = is_array($dec) ? $dec : [];
            } else {
                $r['features'] = [];
            }
        }
        unset($r);
        Response::success(['packs' => $rows]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->prepare('SELECT * FROM packs WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $pack = $st->fetch();
        if (!$pack) {
            Response::error('Pack introuvable', 404);
        }
        $pack['public_code'] = sprintf('PE-%08d', $id);
        if (!empty($pack['features_json']) && is_string($pack['features_json'])) {
            $dec = json_decode($pack['features_json'], true);
            $pack['features'] = is_array($dec) ? $dec : [];
        } else {
            $pack['features'] = [];
        }
        $f = $pdo->prepare(
            'SELECT f.* FROM pack_formations pf INNER JOIN formations f ON f.id = pf.formation_id WHERE pf.pack_id = ? ORDER BY f.titre ASC'
        );
        $f->execute([$id]);
        $e = $pdo->prepare(
            'SELECT e.id, e.numero_etudiant, CONCAT(u.nom, " ", u.prenom) AS nom_prenom
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.pack_id = ?'
        );
        $e->execute([$id]);
        Response::success(['pack' => $pack, 'formations' => $f->fetchAll(), 'etudiants' => $e->fetchAll()]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $categorie = trim((string) ($body['categorie'] ?? 'mixte'));
        if ($categorie === '') {
            $categorie = 'mixte';
        }
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_group' => 'required|in:primaire,college,lycee,universite',
            'prix' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $pdo->beginTransaction();
        try {
            $features = $body['features'] ?? [];
            if (!is_array($features)) {
                $features = [];
            }
            $features = array_values(array_filter(array_map(static fn ($x) => is_string($x) ? trim($x) : '', $features), static fn ($x) => $x !== ''));
            $featuresJson = json_encode($features, JSON_UNESCAPED_UNICODE) ?: '[]';
            $delta = (string) ($body['description_delta'] ?? $body['description'] ?? '');
            $planType = trim((string) ($body['plan_type'] ?? 'monthly'));
            if ($planType === '') {
                $planType = 'monthly';
            }
            $st = $pdo->prepare(
                'INSERT INTO packs (
                    nom, niveau_group, categorie, prix, description, duree_heures,
                    plan_type, duration_days, course_limit, description_delta, features_json,
                    is_active, is_featured, formation_cadre_id
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
            );
            $st->execute([
                (string) $body['nom'],
                (string) $body['niveau_group'],
                $categorie,
                (float) $body['prix'],
                (string) ($body['description'] ?? ''),
                (int) ($body['duree_heures'] ?? 0),
                $planType,
                (int) ($body['duration_days'] ?? 30),
                isset($body['course_limit']) ? (int) $body['course_limit'] : null,
                $delta,
                $featuresJson,
                array_key_exists('is_active', $body) ? ((bool) $body['is_active'] ? 1 : 0) : 1,
                array_key_exists('is_featured', $body) ? ((bool) $body['is_featured'] ? 1 : 0) : 0,
                isset($body['formation_cadre_id']) ? (int) $body['formation_cadre_id'] : null,
            ]);
            $id = (int) $pdo->lastInsertId();
            $this->syncFormations($pdo, $id, $body['formations_ids'] ?? []);
            $pdo->commit();
            Response::success(['id' => $id], 201);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de créer le pack', 500);
        }
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $categorie = trim((string) ($body['categorie'] ?? 'mixte'));
        if ($categorie === '') {
            $categorie = 'mixte';
        }
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_group' => 'required|in:primaire,college,lycee,universite',
            'prix' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $pdo->beginTransaction();
        try {
            $features = $body['features'] ?? [];
            if (!is_array($features)) {
                $features = [];
            }
            $features = array_values(array_filter(array_map(static fn ($x) => is_string($x) ? trim($x) : '', $features), static fn ($x) => $x !== ''));
            $featuresJson = json_encode($features, JSON_UNESCAPED_UNICODE) ?: '[]';
            $delta = (string) ($body['description_delta'] ?? $body['description'] ?? '');
            $planType = trim((string) ($body['plan_type'] ?? 'monthly'));
            if ($planType === '') {
                $planType = 'monthly';
            }
            $st = $pdo->prepare(
                'UPDATE packs SET
                    nom=?, niveau_group=?, categorie=?, prix=?, description=?, duree_heures=?,
                    plan_type=?, duration_days=?, course_limit=?, description_delta=?, features_json=?,
                    is_active=?, is_featured=?, formation_cadre_id=?
                 WHERE id=? AND deleted_at IS NULL'
            );
            $st->execute([
                (string) $body['nom'],
                (string) $body['niveau_group'],
                $categorie,
                (float) $body['prix'],
                (string) ($body['description'] ?? ''),
                (int) ($body['duree_heures'] ?? 0),
                $planType,
                (int) ($body['duration_days'] ?? 30),
                isset($body['course_limit']) ? (int) $body['course_limit'] : null,
                $delta,
                $featuresJson,
                array_key_exists('is_active', $body) ? ((bool) $body['is_active'] ? 1 : 0) : 1,
                array_key_exists('is_featured', $body) ? ((bool) $body['is_featured'] ? 1 : 0) : 0,
                isset($body['formation_cadre_id']) ? (int) $body['formation_cadre_id'] : null,
                $id,
            ]);
            if ($st->rowCount() === 0) {
                Response::error('Pack introuvable', 404);
            }
            $this->syncFormations($pdo, $id, $body['formations_ids'] ?? []);
            $pdo->commit();
            Response::success(['updated' => true]);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de mettre à jour le pack', 500);
        }
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $hard = !empty($request->query['hard']);
        if ($hard) {
            $st = $pdo->prepare('DELETE FROM packs WHERE id = ?');
            $st->execute([$id]);
        } else {
            $st = $pdo->prepare('UPDATE packs SET deleted_at = NOW() WHERE id = ? AND deleted_at IS NULL');
            $st->execute([$id]);
        }
        if ($st->rowCount() === 0) {
            Response::error('Pack introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function assigner(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $etudiantId = (int) ($body['etudiant_id'] ?? 0);
        if ($etudiantId <= 0) {
            Response::error('etudiant_id requis', 422);
        }
        $pdo = Database::pdo();
        $pdo->prepare('UPDATE etudiants SET pack_id = ? WHERE id = ?')->execute([$id, $etudiantId]);
        $pdo->prepare('INSERT INTO notifications (user_id, titre, corps, type, lu, created_at)
            SELECT e.user_id, ?, ?, ?, 0, NOW() FROM etudiants e WHERE e.id = ?')
            ->execute(['Pack assigné', 'Un nouveau pack vous a été assigné.', 'pack_assigne', $etudiantId]);
        Response::success(['assigned' => true]);
    }

    public function niveau(Request $request): void
    {
        $g = (string) ($request->routeParams['groupe'] ?? '');
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->prepare('SELECT * FROM packs WHERE niveau_group = ? AND deleted_at IS NULL ORDER BY nom ASC');
        $st->execute([$g]);
        Response::success(['packs' => $st->fetchAll()]);
    }

    public function mesPacks(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->prepare(
            'SELECT p.*,
                (SELECT COUNT(*) FROM pack_formations pf WHERE pf.pack_id = p.id) AS formations_count
             FROM etudiants e
             INNER JOIN packs p ON p.id = e.pack_id
             WHERE e.user_id = ? AND p.deleted_at IS NULL'
        );
        $st->execute([$userId]);
        Response::success(['packs' => $st->fetchAll()]);
    }

    public function reserver(Request $request): void
    {
        $packId = (int) ($request->routeParams['id'] ?? 0);
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->prepare('SELECT id FROM etudiants WHERE user_id = ? LIMIT 1');
        $st->execute([$userId]);
        $etudiantId = (int) ($st->fetchColumn() ?: 0);
        if ($etudiantId <= 0) {
            Response::error('Profil étudiant introuvable', 404);
        }
        $pdo->prepare('INSERT INTO pack_reservations (pack_id, etudiant_id, statut, created_at) VALUES (?, ?, "en_attente", NOW())')
            ->execute([$packId, $etudiantId]);
        Response::success(['reserved' => true]);
    }

    /**
     * @param mixed $ids
     */
    private function syncFormations(\PDO $pdo, int $packId, mixed $ids): void
    {
        $pdo->prepare('DELETE FROM pack_formations WHERE pack_id = ?')->execute([$packId]);
        if (!is_array($ids)) {
            return;
        }
        $ins = $pdo->prepare('INSERT IGNORE INTO pack_formations (pack_id, formation_id) VALUES (?, ?)');
        foreach ($ids as $v) {
            $fid = (int) $v;
            if ($fid > 0) {
                $ins->execute([$packId, $fid]);
            }
        }
    }
}
