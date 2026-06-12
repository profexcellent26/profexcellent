<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class FormationController
{
    private static bool $extrasEnsured = false;

    private static function ensureFormationExtras(\PDO $pdo): void
    {
        if (self::$extrasEnsured) {
            return;
        }
        self::$extrasEnsured = true;
        try {
            $pdo->exec('ALTER TABLE formations ADD COLUMN categorie_id INT NULL DEFAULT NULL');
        } catch (\Throwable) {
        }
        try {
            $pdo->exec('ALTER TABLE formations ADD COLUMN pourcentage_enseignant DECIMAL(6,2) NULL DEFAULT NULL');
        } catch (\Throwable) {
        }
    }

    public function index(Request $request): void
    {
        $pdo = Database::pdo();
        self::ensureFormationExtras($pdo);
        $type = trim((string) ($request->query['type'] ?? ''));
        $statut = trim((string) ($request->query['statut'] ?? ''));
        $niveauId = (int) ($request->query['niveau_id'] ?? 0);
        $ensId = (int) ($request->query['enseignant_id'] ?? 0);
        $where = ['1=1'];
        $params = [];
        if ($type !== '') {
            $where[] = 'f.type = ?';
            $params[] = $type;
        }
        if ($statut !== '') {
            $where[] = 'f.statut = ?';
            $params[] = $statut;
        }
        if ($niveauId > 0) {
            $where[] = 'f.niveau_id = ?';
            $params[] = $niveauId;
        }
        if ($ensId > 0) {
            $where[] = 'f.enseignant_id = ?';
            $params[] = $ensId;
        }
        $sql = 'SELECT
                f.*,
                m.nom AS matiere_nom,
                n.nom_fr AS niveau_nom,
                CONCAT(u.nom, " ", u.prenom) AS enseignant_nom,
                (SELECT COUNT(*) FROM formation_inscriptions fi WHERE fi.formation_id = f.id) AS etudiants_inscrits
            FROM formations f
            LEFT JOIN matieres m ON m.id = f.matiere_id
            LEFT JOIN niveaux_scolaires n ON n.id = f.niveau_id
            LEFT JOIN enseignants e ON e.id = f.enseignant_id
            LEFT JOIN users u ON u.id = e.user_id
            WHERE ' . implode(' AND ', $where) . '
            ORDER BY f.created_at DESC';
        $st = $pdo->prepare($sql);
        $st->execute($params);
        Response::success(['formations' => $st->fetchAll()]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        self::ensureFormationExtras($pdo);
        $st = $pdo->prepare('SELECT * FROM formations WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $f = $st->fetch();
        if (!$f) {
            Response::error('Formation introuvable', 404);
        }
        Response::success(['formation' => $f]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'titre' => 'required|min:3',
            'description' => 'required|min:3',
            'type' => 'required|in:live,video,presentiel,distance,domicile,individuel,groupe',
            'enseignant_id' => 'required|int',
            'matiere_id' => 'required|int',
            'niveau_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        self::ensureFormationExtras($pdo);
        $st = $pdo->prepare(
            'INSERT INTO formations
            (titre, description, type, enseignant_id, matiere_id, niveau_id, categorie_id, pack_id, prix, duree_heures, lien_live, video_url, thumbnail_url, statut, date_debut, date_fin, max_etudiants, pourcentage_enseignant, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $pourcent = null;
        if (isset($body['pourcentage_enseignant']) && $body['pourcentage_enseignant'] !== '') {
            $pourcent = (float) $body['pourcentage_enseignant'];
        }
        $st->execute([
            (string) $body['titre'],
            (string) $body['description'],
            (string) $body['type'],
            (int) $body['enseignant_id'],
            (int) $body['matiere_id'],
            (int) $body['niveau_id'],
            isset($body['categorie_id']) ? (int) $body['categorie_id'] : null,
            isset($body['pack_id']) ? (int) $body['pack_id'] : null,
            (float) ($body['prix'] ?? 0),
            (int) ($body['duree_heures'] ?? 0),
            (string) ($body['lien_live'] ?? ''),
            (string) ($body['video_url'] ?? ''),
            (string) ($body['thumbnail_url'] ?? ''),
            (string) ($body['statut'] ?? 'brouillon'),
            (string) ($body['date_debut'] ?? null),
            (string) ($body['date_fin'] ?? null),
            isset($body['max_etudiants']) ? (int) $body['max_etudiants'] : null,
            $pourcent,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'titre' => 'required|min:3',
            'description' => 'required|min:3',
            'type' => 'required|in:live,video,presentiel,distance,domicile,individuel,groupe',
            'enseignant_id' => 'required|int',
            'matiere_id' => 'required|int',
            'niveau_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        self::ensureFormationExtras($pdo);
        $pourcent = null;
        if (isset($body['pourcentage_enseignant']) && $body['pourcentage_enseignant'] !== '') {
            $pourcent = (float) $body['pourcentage_enseignant'];
        }
        $st = $pdo->prepare(
            'UPDATE formations SET
             titre=?, description=?, type=?, enseignant_id=?, matiere_id=?, niveau_id=?, categorie_id=?, pack_id=?, prix=?, duree_heures=?, lien_live=?, video_url=?, thumbnail_url=?, statut=?, date_debut=?, date_fin=?, max_etudiants=?, pourcentage_enseignant=?
             WHERE id=?'
        );
        $st->execute([
            (string) $body['titre'],
            (string) $body['description'],
            (string) $body['type'],
            (int) $body['enseignant_id'],
            (int) $body['matiere_id'],
            (int) $body['niveau_id'],
            isset($body['categorie_id']) ? (int) $body['categorie_id'] : null,
            isset($body['pack_id']) ? (int) $body['pack_id'] : null,
            (float) ($body['prix'] ?? 0),
            (int) ($body['duree_heures'] ?? 0),
            (string) ($body['lien_live'] ?? ''),
            (string) ($body['video_url'] ?? ''),
            (string) ($body['thumbnail_url'] ?? ''),
            (string) ($body['statut'] ?? 'brouillon'),
            (string) ($body['date_debut'] ?? null),
            (string) ($body['date_fin'] ?? null),
            isset($body['max_etudiants']) ? (int) $body['max_etudiants'] : null,
            $pourcent,
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Formation introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('DELETE FROM formations WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Formation introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function publier(Request $request): void
    {
        $this->setStatus((int) ($request->routeParams['id'] ?? 0), 'publie');
    }

    public function archiver(Request $request): void
    {
        $this->setStatus((int) ($request->routeParams['id'] ?? 0), 'archive');
    }

    public function etudiants(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT fi.id, fi.created_at, e.id AS etudiant_id, e.numero_etudiant, CONCAT(u.nom, " ", u.prenom) AS etudiant_nom
             FROM formation_inscriptions fi
             INNER JOIN etudiants e ON e.id = fi.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE fi.formation_id = ?
             ORDER BY fi.created_at DESC'
        );
        $st->execute([$id]);
        Response::success(['etudiants' => $st->fetchAll()]);
    }

    public function inscrire(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $etudiantId = (int) ($body['etudiant_id'] ?? 0);
        if ($etudiantId <= 0) {
            Response::error('etudiant_id requis', 422);
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare('INSERT IGNORE INTO formation_inscriptions (formation_id, etudiant_id, created_at) VALUES (?, ?, NOW())');
        $st->execute([$id, $etudiantId]);
        Response::success(['inscrit' => true]);
    }

    private function setStatus(int $id, string $status): void
    {
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE formations SET statut = ? WHERE id = ?');
        $st->execute([$status, $id]);
        if ($st->rowCount() === 0) {
            Response::error('Formation introuvable', 404);
        }
        Response::success(['updated' => true, 'statut' => $status]);
    }
}
