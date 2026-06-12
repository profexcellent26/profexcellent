<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class PaieEnseignantController
{
    public function rapportMensuel(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        if ($mois < 1 || $mois > 12) {
            Response::error('Mois invalide', 422);
        }
        $pdo = Database::pdo();

        $st = $pdo->prepare(
            'SELECT
                COUNT(*) AS total_paies,
                SUM(CASE WHEN statut = "attente" THEN 1 ELSE 0 END) AS total_attente,
                SUM(CASE WHEN statut = "approuve" THEN 1 ELSE 0 END) AS total_approuve,
                COALESCE(SUM(CASE WHEN statut = "approuve" THEN salaire_net ELSE 0 END), 0) AS montant_total_net
             FROM paies_enseignants
             WHERE mois = ? AND annee = ?'
        );
        $st->execute([$mois, $annee]);
        $summary = $st->fetch() ?: [];

        $items = $pdo->prepare(
            'SELECT
                p.*,
                CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM paies_enseignants p
             INNER JOIN enseignants e ON e.id = p.enseignant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ?
             ORDER BY enseignant_nom ASC'
        );
        $items->execute([$mois, $annee]);
        Response::success([
            'mois' => $mois,
            'annee' => $annee,
            'summary' => $summary,
            'items' => $items->fetchAll(),
        ]);
    }

    public function generer(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'enseignant_id' => 'required|int',
            'mois' => 'required|int',
            'annee' => 'required|int',
        ]);
        if ($errors !== []) {
            Response::error('Validation', 422, $errors);
        }
        $enseignantId = (int) $body['enseignant_id'];
        $mois = (int) $body['mois'];
        $annee = (int) $body['annee'];
        if ($mois < 1 || $mois > 12) {
            Response::error('Mois invalide', 422);
        }

        $pdo = Database::pdo();
        $ens = $this->loadEnseignant($pdo, $enseignantId);
        if ($ens === null) {
            Response::error('Enseignant introuvable', 404);
        }

        $exists = $pdo->prepare(
            'SELECT id FROM paies_enseignants WHERE enseignant_id = ? AND mois = ? AND annee = ? LIMIT 1'
        );
        $exists->execute([$enseignantId, $mois, $annee]);
        if ($exists->fetch()) {
            Response::error('Une paie existe déjà pour cet enseignant et cette période.', 409);
        }

        $row = $this->computeAndInsert($pdo, $ens, $mois, $annee);
        Response::success(['paie' => $row]);
    }

    public function genererMasse(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'mois' => 'required|int',
            'annee' => 'required|int',
        ]);
        if ($errors !== []) {
            Response::error('Validation', 422, $errors);
        }
        $mois = (int) $body['mois'];
        $annee = (int) $body['annee'];
        if ($mois < 1 || $mois > 12) {
            Response::error('Mois invalide', 422);
        }

        $pdo = Database::pdo();
        $list = $pdo->query(
            'SELECT e.id FROM enseignants e INNER JOIN users u ON u.id = e.user_id WHERE u.status = "active"'
        )->fetchAll();
        if ($list === []) {
            $list = $pdo->query('SELECT id FROM enseignants')->fetchAll();
        }

        $created = 0;
        $skipped = 0;
        foreach ($list as $r) {
            $eid = (int) $r['id'];
            $exists = $pdo->prepare(
                'SELECT id FROM paies_enseignants WHERE enseignant_id = ? AND mois = ? AND annee = ? LIMIT 1'
            );
            $exists->execute([$eid, $mois, $annee]);
            if ($exists->fetch()) {
                ++$skipped;
                continue;
            }
            $ens = $this->loadEnseignant($pdo, $eid);
            if ($ens === null) {
                continue;
            }
            $this->computeAndInsert($pdo, $ens, $mois, $annee);
            ++$created;
        }

        Response::success([
            'mois' => $mois,
            'annee' => $annee,
            'created' => $created,
            'skipped_existing' => $skipped,
        ]);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $body = $request->json();
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM paies_enseignants WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Paie introuvable', 404);
        }

        $statut = isset($body['statut']) ? strtolower(trim((string) $body['statut'])) : null;
        if ($statut !== null && !in_array($statut, ['attente', 'approuve', 'refuse'], true)) {
            Response::error('Statut invalide', 422);
        }
        $deductions = isset($body['deductions']) ? (float) $body['deductions'] : null;
        $notes = isset($body['notes']) ? trim((string) $body['notes']) : null;

        $brut = (float) $row['salaire_brut'];
        $ded = $deductions ?? (float) $row['deductions'];
        if ($ded < 0) {
            $ded = 0.0;
        }
        $net = round(max(0, $brut - $ded), 2);

        $sets = [];
        $params = [];
        if ($statut !== null) {
            $sets[] = 'statut = ?';
            $params[] = $statut;
        }
        if ($deductions !== null) {
            $sets[] = 'deductions = ?';
            $params[] = $ded;
            $sets[] = 'salaire_net = ?';
            $params[] = $net;
        }
        if ($notes !== null) {
            $sets[] = 'notes = ?';
            $params[] = $notes === '' ? null : $notes;
        }
        if ($sets === []) {
            Response::success(['paie' => $row]);
        }
        $params[] = $id;
        $sql = 'UPDATE paies_enseignants SET ' . implode(', ', $sets) . ' WHERE id = ?';
        $pdo->prepare($sql)->execute($params);

        $st2 = $pdo->prepare('SELECT p.*, CONCAT(u.nom, " ", u.prenom) AS enseignant_nom FROM paies_enseignants p INNER JOIN enseignants e ON e.id = p.enseignant_id INNER JOIN users u ON u.id = e.user_id WHERE p.id = ?');
        $st2->execute([$id]);
        Response::success(['paie' => $st2->fetch()]);
    }

    /**
     * @return array<string, mixed>|null
     */
    private function loadEnseignant(\PDO $pdo, int $id): ?array
    {
        $st = $pdo->prepare(
            'SELECT e.id, e.salaire, e.salaire_mode FROM enseignants e INNER JOIN users u ON u.id = e.user_id WHERE e.id = ? LIMIT 1'
        );
        $st->execute([$id]);
        $r = $st->fetch();
        return $r ?: null;
    }

    /**
     * @param array<string, mixed> $ens
     * @return array<string, mixed>
     */
    private function computeAndInsert(\PDO $pdo, array $ens, int $mois, int $annee): array
    {
        $eid = (int) $ens['id'];
        $mode = strtolower(trim((string) ($ens['salaire_mode'] ?? 'mensuel')));
        if (!in_array($mode, ['mensuel', 'horaire'], true)) {
            $mode = 'mensuel';
        }
        $rate = (float) $ens['salaire'];
        $heures = $this->heuresEffectuees($pdo, $eid, $mois, $annee);

        if ($mode === 'horaire') {
            $brut = round($heures * $rate, 2);
        } else {
            $brut = round($rate, 2);
        }

        $ded = 0.0;
        $net = round(max(0, $brut - $ded), 2);

        $ins = $pdo->prepare(
            'INSERT INTO paies_enseignants (enseignant_id, mois, annee, heures, salaire_brut, deductions, salaire_net, statut)
             VALUES (?, ?, ?, ?, ?, ?, ?, "attente")'
        );
        $ins->execute([$eid, $mois, $annee, $heures, $brut, $ded, $net]);
        $newId = (int) $pdo->lastInsertId();

        $st = $pdo->prepare(
            'SELECT p.*, CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM paies_enseignants p
             INNER JOIN enseignants e ON e.id = p.enseignant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.id = ?'
        );
        $st->execute([$newId]);
        $row = $st->fetch();
        return is_array($row) ? $row : [];
    }

    private function heuresEffectuees(\PDO $pdo, int $enseignantId, int $mois, int $annee): float
    {
        $st = $pdo->prepare(
            'SELECT COALESCE(SUM(
                GREATEST(0, TIMESTAMPDIFF(MINUTE, heure_debut, heure_fin)) / 60.0
            ), 0) AS h
            FROM seances
            WHERE enseignant_id = ?
              AND MONTH(`date`) = ?
              AND YEAR(`date`) = ?
              AND statut = "effectuee"'
        );
        $st->execute([$enseignantId, $mois, $annee]);
        $row = $st->fetch();
        $h = (float) ($row['h'] ?? 0);
        return round($h, 2);
    }
}
