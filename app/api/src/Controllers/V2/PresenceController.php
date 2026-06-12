<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class PresenceController
{
    public function marquer(Request $request): void
    {
        $body = $request->json();
        $seanceId = (int) ($body['seance_id'] ?? 0);
        $items = $body['presences'] ?? [];
        if ($seanceId <= 0 || !is_array($items) || $items === []) {
            Response::error('seance_id et presences requis', 422);
        }

        $pdo = Database::pdo();
        $pdo->beginTransaction();
        try {
            $up = $pdo->prepare(
                'INSERT INTO presences (seance_id, etudiant_id, statut, marked_at)
                 VALUES (?, ?, ?, NOW())
                 ON DUPLICATE KEY UPDATE statut = VALUES(statut), marked_at = NOW()'
            );
            foreach ($items as $row) {
                if (!is_array($row)) {
                    continue;
                }
                $etudiantId = (int) ($row['etudiant_id'] ?? 0);
                $statut = (string) ($row['statut'] ?? '');
                if ($etudiantId <= 0 || !in_array($statut, ['present', 'absent', 'retard'], true)) {
                    continue;
                }
                $up->execute([$seanceId, $etudiantId, $statut]);
            }
            $pdo->commit();
            Response::success(['saved' => true]);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de marquer les présences', 500);
        }
    }

    public function seance(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                p.id, p.etudiant_id, p.statut, p.marked_at,
                e.numero_etudiant,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom
             FROM presences p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.seance_id = ?
             ORDER BY etudiant_nom ASC'
        );
        $st->execute([$id]);
        Response::success(['presences' => $st->fetchAll()]);
    }

    public function etudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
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
        $st->execute([$id, $mois, $annee]);
        Response::success(['presences' => $st->fetchAll()]);
    }

    public function rapport(Request $request): void
    {
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        if ($groupeId <= 0) {
            Response::error('groupe_id requis', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                e.id AS etudiant_id,
                e.numero_etudiant,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom,
                SUM(CASE WHEN p.statut = "present" THEN 1 ELSE 0 END) AS present_count,
                SUM(CASE WHEN p.statut = "absent" THEN 1 ELSE 0 END) AS absent_count,
                SUM(CASE WHEN p.statut = "retard" THEN 1 ELSE 0 END) AS retard_count,
                COUNT(p.id) AS total_count
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN presences p ON p.etudiant_id = e.id
             LEFT JOIN seances s ON s.id = p.seance_id
                AND MONTH(s.date) = ? AND YEAR(s.date) = ?
             WHERE e.groupe_id = ?
             GROUP BY e.id, e.numero_etudiant, etudiant_nom
             ORDER BY etudiant_nom ASC'
        );
        $st->execute([$mois, $annee, $groupeId]);
        $rows = $st->fetchAll();
        foreach ($rows as &$r) {
            $total = (int) $r['total_count'];
            $present = (int) $r['present_count'];
            $r['taux_presence'] = $total > 0 ? round(($present * 100) / $total, 2) : 0.0;
        }
        Response::success(['items' => $rows]);
    }

    /**
     * Vue jour : statistiques et liste des étudiants d'un groupe avec statut agrégé pour une date.
     */
    public function jour(Request $request): void
    {
        $date = (string) ($request->query['date'] ?? date('Y-m-d'));
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        if ($groupeId <= 0) {
            Response::error('groupe_id requis', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                e.id AS etudiant_id,
                e.numero_etudiant,
                e.niveau_scolaire AS niveau,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom,
                (SELECT COUNT(*) FROM presences p
                    INNER JOIN seances s ON s.id = p.seance_id
                    WHERE p.etudiant_id = e.id AND s.date = ? AND p.statut = \'absent\') AS c_abs,
                (SELECT COUNT(*) FROM presences p
                    INNER JOIN seances s ON s.id = p.seance_id
                    WHERE p.etudiant_id = e.id AND s.date = ? AND p.statut = \'retard\') AS c_ret,
                (SELECT COUNT(*) FROM presences p
                    INNER JOIN seances s ON s.id = p.seance_id
                    WHERE p.etudiant_id = e.id AND s.date = ? AND p.statut = \'present\') AS c_pre
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE e.groupe_id = ?
             ORDER BY etudiant_nom ASC'
        );
        $st->execute([$date, $date, $date, $groupeId]);
        $rows = $st->fetchAll();
        $items = [];
        $presents = 0;
        $absents = 0;
        $retards = 0;
        foreach ($rows as $r) {
            $ca = (int) $r['c_abs'];
            $cr = (int) $r['c_ret'];
            $cp = (int) $r['c_pre'];
            $statut = null;
            if ($ca > 0) {
                $statut = 'absent';
                ++$absents;
            } elseif ($cr > 0) {
                $statut = 'retard';
                ++$retards;
            } elseif ($cp > 0) {
                $statut = 'present';
                ++$presents;
            }
            $items[] = [
                'etudiant_id' => (int) $r['etudiant_id'],
                'numero_etudiant' => $r['numero_etudiant'],
                'etudiant_nom' => $r['etudiant_nom'],
                'niveau' => $r['niveau'],
                'statut' => $statut,
            ];
        }

        Response::success([
            'date' => $date,
            'presents' => $presents,
            'absents' => $absents,
            'retards' => $retards,
            'items' => $items,
        ]);
    }

    /**
     * Applique un statut à toutes les présences de l'étudiant pour les séances de ce jour.
     */
    public function marquerJour(Request $request): void
    {
        $body = $request->json();
        $date = (string) ($body['date'] ?? '');
        $etudiantId = (int) ($body['etudiant_id'] ?? 0);
        $statut = (string) ($body['statut'] ?? '');
        if ($date === '' || $etudiantId <= 0 || !in_array($statut, ['present', 'absent', 'retard'], true)) {
            Response::error('date, etudiant_id et statut requis', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE presences p
             INNER JOIN seances s ON s.id = p.seance_id
             SET p.statut = ?, p.marked_at = NOW()
             WHERE p.etudiant_id = ? AND s.date = ?'
        );
        $st->execute([$statut, $etudiantId, $date]);
        Response::success(['updated' => $st->rowCount()]);
    }
}
