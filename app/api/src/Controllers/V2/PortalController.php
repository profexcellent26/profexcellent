<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class PortalController
{
    public function profMesEtudiants(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                e.id, e.numero_etudiant, e.niveau_scolaire, e.status,
                g.nom AS groupe_nom,
                CONCAT(u.nom, " ", u.prenom) AS nom_prenom
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN groupes g ON g.id = e.groupe_id
             WHERE g.enseignant_id = ?
             ORDER BY nom_prenom ASC'
        );
        $st->execute([$ensId]);
        Response::success(['etudiants' => $st->fetchAll()]);
    }

    public function profMesSeances(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        [$start, $end] = $this->weekRange((string) ($request->query['semaine'] ?? ''));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.*, g.nom AS groupe_nom, m.nom AS matiere_nom
             FROM seances s
             LEFT JOIN groupes g ON g.id = s.groupe_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE s.enseignant_id = ? AND s.date BETWEEN ? AND ?
             ORDER BY s.date ASC, s.heure_debut ASC'
        );
        $st->execute([$ensId, $start, $end]);
        Response::success(['items' => $st->fetchAll(), 'semaine' => $start, 'fin' => $end]);
    }

    public function profSetSeanceStatut(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $pdo = Database::pdo();
        $own = $pdo->prepare('SELECT id FROM seances WHERE id = ? AND enseignant_id = ? LIMIT 1');
        $own->execute([$id, $ensId]);
        if (!$own->fetch()) {
            Response::error('Séance introuvable', 404);
        }
        $st = $pdo->prepare('UPDATE seances SET satisfait = ?, payee = ? WHERE id = ?');
        $st->execute([!empty($body['satisfait']) ? 1 : 0, !empty($body['payee']) ? 1 : 0, $id]);
        Response::success(['updated' => true]);
    }

    public function profMesGroupes(Request $request): void
    {
        $ensId = $this->enseignantIdFromUser($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT g.*, n.nom_fr AS niveau_nom, m.nom AS matiere_nom
             FROM groupes g
             LEFT JOIN niveaux_scolaires n ON n.id = g.niveau_id
             LEFT JOIN matieres m ON m.id = g.matiere_id
             WHERE g.enseignant_id = ?
             ORDER BY g.nom ASC'
        );
        $st->execute([$ensId]);
        Response::success(['groupes' => $st->fetchAll()]);
    }

    public function profPlanning(Request $request): void
    {
        $this->profMesSeances($request);
    }

    public function etudiantMonProfil(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT e.*, u.nom, u.prenom, u.email, u.telephone, u.photo, g.nom AS groupe_nom
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN groupes g ON g.id = e.groupe_id
             WHERE e.user_id = ? LIMIT 1'
        );
        $st->execute([$userId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Profil étudiant introuvable', 404);
        }
        Response::success(['profil' => $row]);
    }

    public function etudiantMesSeances(Request $request): void
    {
        $etu = $this->etudiantRow($request);
        [$start, $end] = $this->weekRange((string) ($request->query['semaine'] ?? ''));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.*, m.nom AS matiere_nom, CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM seances s
             LEFT JOIN matieres m ON m.id = s.matiere_id
             LEFT JOIN enseignants e ON e.id = s.enseignant_id
             LEFT JOIN users u ON u.id = e.user_id
             WHERE s.groupe_id = ? AND s.date BETWEEN ? AND ?
             ORDER BY s.date ASC, s.heure_debut ASC'
        );
        $st->execute([(int) $etu['groupe_id'], $start, $end]);
        Response::success(['items' => $st->fetchAll()]);
    }

    public function etudiantMesPaiements(Request $request): void
    {
        $etu = $this->etudiantRow($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM paiements WHERE etudiant_id = ? ORDER BY annee DESC, mois DESC');
        $st->execute([(int) $etu['id']]);
        Response::success(['paiements' => $st->fetchAll()]);
    }

    public function etudiantMesPresences(Request $request): void
    {
        $etu = $this->etudiantRow($request);
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT p.*, s.date, s.heure_debut, s.heure_fin, m.nom AS matiere_nom
             FROM presences p
             INNER JOIN seances s ON s.id = p.seance_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE p.etudiant_id = ? AND MONTH(s.date) = ? AND YEAR(s.date) = ?
             ORDER BY s.date DESC, s.heure_debut DESC'
        );
        $st->execute([(int) $etu['id'], $mois, $annee]);
        Response::success(['presences' => $st->fetchAll()]);
    }

    public function etudiantMesRapports(Request $request): void
    {
        $etu = $this->etudiantRow($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT r.*, CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM rapports r
             INNER JOIN enseignants e ON e.id = r.enseignant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE r.etudiant_id = ?
             ORDER BY r.created_at DESC'
        );
        $st->execute([(int) $etu['id']]);
        Response::success(['rapports' => $st->fetchAll()]);
    }

    public function etudiantMesFormations(Request $request): void
    {
        $etu = $this->etudiantRow($request);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT f.*
             FROM formations f
             LEFT JOIN packs p ON p.id = f.pack_id
             LEFT JOIN etudiants e ON e.pack_id = p.id
             WHERE e.id = ?
             ORDER BY f.created_at DESC'
        );
        $st->execute([(int) $etu['id']]);
        Response::success(['formations' => $st->fetchAll()]);
    }

    public function etudiantNotifications(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC');
        $st->execute([$userId]);
        Response::success(['notifications' => $st->fetchAll()]);
    }

    private function enseignantIdFromUser(Request $request): int
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT id FROM enseignants WHERE user_id = ? LIMIT 1');
        $st->execute([$userId]);
        $id = (int) ($st->fetchColumn() ?: 0);
        if ($id <= 0) {
            Response::error('Profil enseignant introuvable', 403);
        }
        return $id;
    }

    /**
     * @return array<string,mixed>
     */
    private function etudiantRow(Request $request): array
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM etudiants WHERE user_id = ? LIMIT 1');
        $st->execute([$userId]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Profil étudiant introuvable', 403);
        }
        return $row;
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
