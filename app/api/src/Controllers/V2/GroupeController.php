<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class GroupeController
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
            $where[] = '(g.nom LIKE ? OR n.nom_fr LIKE ? OR m.nom LIKE ? OR CONCAT(u.nom, " ", u.prenom) LIKE ? OR CAST(g.id AS CHAR) LIKE ?)';
            $s = '%' . $search . '%';
            $params[] = $s;
            $params[] = $s;
            $params[] = $s;
            $params[] = $s;
            $params[] = $s;
        }
        $whereSql = implode(' AND ', $where);

        $countSt = $pdo->prepare(
            "SELECT COUNT(*) FROM groupes g
             INNER JOIN niveaux_scolaires n ON n.id = g.niveau_id
             LEFT JOIN matieres m ON m.id = g.matiere_id
             LEFT JOIN enseignants e ON e.id = g.enseignant_id
             LEFT JOIN users u ON u.id = e.user_id
             WHERE {$whereSql}"
        );
        $countSt->execute($params);
        $total = (int) $countSt->fetchColumn();

        $listSt = $pdo->prepare(
            "SELECT
                g.*,
                n.nom_fr AS niveau_nom,
                m.nom AS matiere_nom,
                CONCAT(u.nom, ' ', u.prenom) AS enseignant_nom,
                (SELECT COUNT(*) FROM etudiants e2 WHERE e2.groupe_id = g.id) AS etudiants_count
             FROM groupes g
             INNER JOIN niveaux_scolaires n ON n.id = g.niveau_id
             LEFT JOIN matieres m ON m.id = g.matiere_id
             LEFT JOIN enseignants e ON e.id = g.enseignant_id
             LEFT JOIN users u ON u.id = e.user_id
             WHERE {$whereSql}
             ORDER BY g.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $listSt->execute($params);
        $items = $listSt->fetchAll();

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
            'SELECT
                g.*,
                n.nom_fr AS niveau_nom,
                m.nom AS matiere_nom,
                CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM groupes g
             INNER JOIN niveaux_scolaires n ON n.id = g.niveau_id
             LEFT JOIN matieres m ON m.id = g.matiere_id
             LEFT JOIN enseignants e ON e.id = g.enseignant_id
             LEFT JOIN users u ON u.id = e.user_id
             WHERE g.id = ? LIMIT 1'
        );
        $st->execute([$id]);
        $g = $st->fetch();
        if (!$g) {
            Response::error('Groupe introuvable', 404);
        }
        Response::success(['groupe' => $g]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_id' => 'required|int',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $dateDebut = $this->nullableDateString($body['date_debut'] ?? null);
        $dateFin = $this->nullableDateString($body['date_fin'] ?? null);
        $st = $pdo->prepare(
            'INSERT INTO groupes (nom, niveau_id, enseignant_id, type_cours, capacite, matiere_id, date_debut, date_fin, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $st->execute([
            trim((string) $body['nom']),
            (int) $body['niveau_id'],
            isset($body['enseignant_id']) ? (int) $body['enseignant_id'] : null,
            (string) $body['type_cours'],
            isset($body['capacite']) ? (int) $body['capacite'] : 0,
            isset($body['matiere_id']) ? (int) $body['matiere_id'] : null,
            $dateDebut,
            $dateFin,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'niveau_id' => 'required|int',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $dateDebut = $this->nullableDateString($body['date_debut'] ?? null);
        $dateFin = $this->nullableDateString($body['date_fin'] ?? null);
        $st = $pdo->prepare(
            'UPDATE groupes
             SET nom = ?, niveau_id = ?, enseignant_id = ?, type_cours = ?, capacite = ?, matiere_id = ?, date_debut = ?, date_fin = ?
             WHERE id = ?'
        );
        $st->execute([
            trim((string) $body['nom']),
            (int) $body['niveau_id'],
            isset($body['enseignant_id']) ? (int) $body['enseignant_id'] : null,
            (string) $body['type_cours'],
            isset($body['capacite']) ? (int) $body['capacite'] : 0,
            isset($body['matiere_id']) ? (int) $body['matiere_id'] : null,
            $dateDebut,
            $dateFin,
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Groupe introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('DELETE FROM groupes WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Groupe introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function etudiants(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT e.id, e.numero_etudiant, e.niveau_scolaire, e.status, u.nom, u.prenom, u.telephone
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.groupe_id = ?
             ORDER BY u.nom ASC, u.prenom ASC'
        );
        $st->execute([$id]);
        Response::success(['etudiants' => $st->fetchAll()]);
    }

    public function addEtudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $etudiantId = (int) ($body['etudiant_id'] ?? 0);
        if ($etudiantId <= 0) {
            Response::error('etudiant_id requis', 422);
        }
        $pdo = Database::pdo();
        $pdo->prepare('UPDATE etudiants SET groupe_id = ? WHERE id = ?')->execute([$id, $etudiantId]);
        Response::success(['added' => true]);
    }

    public function removeEtudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $etudiantId = (int) ($request->routeParams['etudiant_id'] ?? 0);
        $pdo = Database::pdo();
        $pdo->prepare('UPDATE etudiants SET groupe_id = NULL WHERE id = ? AND groupe_id = ?')->execute([$etudiantId, $id]);
        Response::success(['removed' => true]);
    }

    private function nullableDateString(mixed $v): ?string
    {
        if ($v === null) {
            return null;
        }
        $s = trim((string) $v);
        if ($s === '') {
            return null;
        }
        if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $s)) {
            return null;
        }

        return $s;
    }
}
