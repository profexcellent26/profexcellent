<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class RappelController
{
    public function paiements(Request $request): void
    {
        $mois = (int) date('n');
        $annee = (int) date('Y');
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT u.id AS user_id, CONCAT(u.nom, " ", u.prenom) AS nom
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ? AND p.statut IN ("retard","attente")'
        );
        $st->execute([$mois, $annee]);
        $users = $st->fetchAll();
        [$ok, $ko] = $this->send($users, 'Rappel paiement', 'Votre paiement est en attente/retard.', 'paiement_rappel');
        $this->log('paiement', count($users), $ok, $ko, (int) ($request->user->sub ?? 0));
        Response::success(['envoyes' => $ok, 'erreurs' => $ko]);
    }

    public function absences(Request $request): void
    {
        $mois = (int) date('n');
        $annee = (int) date('Y');
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT u.id AS user_id, CONCAT(u.nom, " ", u.prenom) AS nom
             FROM presences p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             INNER JOIN seances s ON s.id = p.seance_id
             WHERE p.statut = "absent" AND MONTH(s.date)=? AND YEAR(s.date)=?
             GROUP BY u.id, nom
             HAVING COUNT(*) > 3'
        );
        $st->execute([$mois, $annee]);
        $users = $st->fetchAll();
        [$ok, $ko] = $this->send($users, 'Alerte absences', 'Absences répétées détectées ce mois.', 'absence_signalee');
        $this->log('absence', count($users), $ok, $ko, (int) ($request->user->sub ?? 0));
        Response::success(['envoyes' => $ok, 'erreurs' => $ko]);
    }

    public function historique(Request $request): void
    {
        $pdo = Database::pdo();
        $st = $pdo->query('SELECT * FROM rappels_log ORDER BY created_at DESC LIMIT 200');
        Response::success(['items' => $st->fetchAll()]);
    }

    /** @param list<array<string,mixed>> $users @return array{0:int,1:int} */
    private function send(array $users, string $title, string $body, string $type): array
    {
        $pdo = Database::pdo();
        $ins = $pdo->prepare('INSERT INTO notifications (user_id, titre, corps, type, lu, created_at) VALUES (?, ?, ?, ?, 0, NOW())');
        $ok = 0;
        $ko = 0;
        foreach ($users as $u) {
            try {
                $ins->execute([(int) $u['user_id'], $title, $body, $type]);
                $ok++;
            } catch (\Throwable) {
                $ko++;
            }
        }
        return [$ok, $ko];
    }

    private function log(string $type, int $dest, int $ok, int $ko, int $by): void
    {
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'INSERT INTO rappels_log (type, destinataires_count, envoyes_count, erreurs_count, envoye_par, created_at)
             VALUES (?, ?, ?, ?, ?, NOW())'
        );
        $st->execute([$type, $dest, $ok, $ko, $by > 0 ? $by : null]);
    }
}
