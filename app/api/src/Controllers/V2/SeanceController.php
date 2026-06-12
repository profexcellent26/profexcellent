<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class SeanceController
{
    public function index(Request $request): void
    {
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $statut = trim((string) ($request->query['statut'] ?? ''));
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        $enseignantId = (int) ($request->query['enseignant_id'] ?? 0);
        $date = trim((string) ($request->query['date'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if (in_array($statut, ['programmee', 'effectuee', 'annulee'], true)) {
            $where[] = 's.statut = ?';
            $params[] = $statut;
        }
        if ($groupeId > 0) {
            $where[] = 's.groupe_id = ?';
            $params[] = $groupeId;
        }
        if ($enseignantId > 0) {
            $where[] = 's.enseignant_id = ?';
            $params[] = $enseignantId;
        }
        if ($date !== '') {
            $where[] = 's.date = ?';
            $params[] = $date;
        }
        $whereSql = implode(' AND ', $where);

        $pdo = Database::pdo();
        $c = $pdo->prepare("SELECT COUNT(*) FROM seances s WHERE {$whereSql}");
        $c->execute($params);
        $total = (int) $c->fetchColumn();

        $sql = "SELECT
            s.*,
            g.nom AS groupe_nom,
            m.nom AS matiere_nom,
            CONCAT(u.nom, ' ', u.prenom) AS enseignant_nom
            FROM seances s
            LEFT JOIN groupes g ON g.id = s.groupe_id
            LEFT JOIN matieres m ON m.id = s.matiere_id
            LEFT JOIN enseignants e ON e.id = s.enseignant_id
            LEFT JOIN users u ON u.id = e.user_id
            WHERE {$whereSql}
            ORDER BY s.date DESC, s.heure_debut DESC
            LIMIT {$perPage} OFFSET {$offset}";
        $st = $pdo->prepare($sql);
        $st->execute($params);

        Response::successList($st->fetchAll(), [
            'current_page' => $page,
            'last_page' => max(1, (int) ceil($total / $perPage)),
            'total' => $total,
        ]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM seances WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $item = $st->fetch();
        if (!$item) {
            Response::error('Séance introuvable', 404);
        }
        Response::success(['seance' => $item]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'groupe_id' => 'required|int',
            'enseignant_id' => 'required|int',
            'matiere_id' => 'required|int',
            'date' => 'required|min:8',
            'heure_debut' => 'required|min:4',
            'heure_fin' => 'required|min:4',
            'type' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'INSERT INTO seances
            (groupe_id, enseignant_id, matiere_id, date, heure_debut, heure_fin, type, lieu_ou_lien, statut, satisfait, payee, validee, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $st->execute([
            (int) $body['groupe_id'],
            (int) $body['enseignant_id'],
            (int) $body['matiere_id'],
            (string) $body['date'],
            (string) $body['heure_debut'],
            (string) $body['heure_fin'],
            (string) $body['type'],
            (string) ($body['lieu_ou_lien'] ?? ''),
            (string) ($body['statut'] ?? 'programmee'),
            !empty($body['satisfait']) ? 1 : 0,
            !empty($body['payee']) ? 1 : 0,
            !empty($body['validee']) ? 1 : 0,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'groupe_id' => 'required|int',
            'enseignant_id' => 'required|int',
            'matiere_id' => 'required|int',
            'date' => 'required|min:8',
            'heure_debut' => 'required|min:4',
            'heure_fin' => 'required|min:4',
            'type' => 'required|in:presentiel,distance,domicile,individuel,groupe',
        ]);
        Validator::failIfAny($errors);

        $role = strtolower((string) ($request->user->role ?? ''));
        $validee = !empty($body['validee']) ? 1 : 0;
        if ($role !== 'admin' && $validee === 1) {
            Response::error('Seul admin peut valider la séance', 403);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE seances
             SET groupe_id=?, enseignant_id=?, matiere_id=?, date=?, heure_debut=?, heure_fin=?, type=?, lieu_ou_lien=?, statut=?, satisfait=?, payee=?, validee=?
             WHERE id=?'
        );
        $st->execute([
            (int) $body['groupe_id'],
            (int) $body['enseignant_id'],
            (int) $body['matiere_id'],
            (string) $body['date'],
            (string) $body['heure_debut'],
            (string) $body['heure_fin'],
            (string) $body['type'],
            (string) ($body['lieu_ou_lien'] ?? ''),
            (string) ($body['statut'] ?? 'programmee'),
            !empty($body['satisfait']) ? 1 : 0,
            !empty($body['payee']) ? 1 : 0,
            $validee,
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Séance introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('DELETE FROM seances WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Séance introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function planning(Request $request): void
    {
        $semaine = trim((string) ($request->query['semaine'] ?? ''));
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        [$start, $end] = $this->weekRange($semaine);
        $pdo = Database::pdo();
        $params = [$start, $end];
        $filter = '';
        if ($groupeId > 0) {
            $filter = ' AND s.groupe_id = ?';
            $params[] = $groupeId;
        }
        $st = $pdo->prepare(
            'SELECT s.*, g.nom AS groupe_nom, m.nom AS matiere_nom
             FROM seances s
             LEFT JOIN groupes g ON g.id = s.groupe_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE s.date BETWEEN ? AND ?' . $filter . '
             ORDER BY s.date ASC, s.heure_debut ASC'
        );
        $st->execute($params);
        Response::success(['semaine' => $start, 'fin' => $end, 'items' => $st->fetchAll()]);
    }

    public function enseignant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $semaine = trim((string) ($request->query['semaine'] ?? ''));
        [$start, $end] = $this->weekRange($semaine);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT * FROM seances WHERE enseignant_id = ? AND date BETWEEN ? AND ? ORDER BY date, heure_debut'
        );
        $st->execute([$id, $start, $end]);
        Response::success(['semaine' => $start, 'fin' => $end, 'items' => $st->fetchAll()]);
    }

    public function groupe(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $semaine = trim((string) ($request->query['semaine'] ?? ''));
        [$start, $end] = $this->weekRange($semaine);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT * FROM seances WHERE groupe_id = ? AND date BETWEEN ? AND ? ORDER BY date, heure_debut'
        );
        $st->execute([$id, $start, $end]);
        Response::success(['semaine' => $start, 'fin' => $end, 'items' => $st->fetchAll()]);
    }

    /**
     * @return array{0:string,1:string}
     */
    private function weekRange(string $semaine): array
    {
        $start = $semaine !== '' ? $semaine : date('Y-m-d', strtotime('monday this week'));
        $end = date('Y-m-d', strtotime($start . ' +6 days'));
        return [$start, $end];
    }
}
