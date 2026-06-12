<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class AbonnementScolaireController
{
    /**
     * @return array{sous_total: float, montant_taxe: float, montant_remise: float, total: float}
     */
    private function computeTotals(
        float $base,
        bool $taxPct,
        float $taxVal,
        bool $remPct,
        float $remVal
    ): array {
        $montantTaxe = $taxPct ? round($base * $taxVal / 100.0, 2) : round($taxVal, 2);
        $montantRemise = $remPct ? round($base * $remVal / 100.0, 2) : round($remVal, 2);
        $total = round($base + $montantTaxe - $montantRemise, 2);

        return [
            'sous_total' => round($base, 2),
            'montant_taxe' => $montantTaxe,
            'montant_remise' => $montantRemise,
            'total' => $total,
        ];
    }

    private function currentSchoolYear(\PDO $pdo): string
    {
        try {
            $v = $pdo->query('SELECT annee_scolaire_courante FROM centre_parametres ORDER BY id DESC LIMIT 1')
                ->fetchColumn();
            $s = trim((string) $v);
            if ($s !== '') {
                return $s;
            }
        } catch (\Throwable) {
        }
        $y = (int) date('Y');
        $m = (int) date('n');
        $start = $m >= 9 ? $y : $y - 1;

        return $start . '-' . ($start + 1);
    }

    public function index(Request $request): void
    {
        $pdo = Database::pdo();
        $statut = trim((string) ($request->query['statut'] ?? ''));
        $search = trim((string) ($request->query['search'] ?? ''));

        $where = ['a.deleted_at IS NULL'];
        $params = [];
        if (in_array($statut, ['actif', 'suspendu', 'expire', 'brouillon'], true)) {
            $where[] = 'a.statut = ?';
            $params[] = $statut;
        }
        if ($search !== '') {
            $where[] = '(CONCAT(u.nom, " ", u.prenom) LIKE ? OR e.nom_parent LIKE ? OR p.nom LIKE ?)';
            $q = '%' . $search . '%';
            $params[] = $q;
            $params[] = $q;
            $params[] = $q;
        }
        $w = implode(' AND ', $where);

        $sql = "SELECT
                a.id,
                a.etudiant_id,
                a.pack_id,
                a.annee_academique,
                a.tarification,
                a.statut,
                a.taxe_est_pourcent,
                a.taxe_valeur,
                a.remise_est_pourcent,
                a.remise_valeur,
                a.sous_total,
                a.montant_taxe,
                a.montant_remise,
                a.total,
                a.remarque,
                a.created_at,
                a.updated_at,
                p.nom AS frais_nom,
                p.prix AS pack_prix,
                CONCAT(u.nom, ' ', u.prenom) AS etudiant_nom,
                e.nom_parent AS parent_nom
            FROM abonnements_scolaires a
            INNER JOIN etudiants e ON e.id = a.etudiant_id
            INNER JOIN users u ON u.id = e.user_id
            INNER JOIN packs p ON p.id = a.pack_id
            WHERE {$w}
            ORDER BY a.id DESC
            LIMIT 500";
        $st = $pdo->prepare($sql);
        $st->execute($params);
        Response::success(['items' => $st->fetchAll()]);
    }

    public function trash(Request $request): void
    {
        $pdo = Database::pdo();
        $st = $pdo->query(
            'SELECT
                a.id,
                a.etudiant_id,
                a.pack_id,
                a.annee_academique,
                a.tarification,
                a.statut,
                a.total,
                a.deleted_at,
                p.nom AS frais_nom,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom,
                e.nom_parent AS parent_nom
            FROM abonnements_scolaires a
            INNER JOIN etudiants e ON e.id = a.etudiant_id
            INNER JOIN users u ON u.id = e.user_id
            INNER JOIN packs p ON p.id = a.pack_id
            WHERE a.deleted_at IS NOT NULL
            ORDER BY a.deleted_at DESC
            LIMIT 500'
        );
        Response::success(['items' => $st->fetchAll()]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'etudiant_id' => 'required|int',
            'pack_id' => 'required|int',
        ]);
        Validator::failIfAny($errors);

        $etudiantId = (int) $body['etudiant_id'];
        $packId = (int) $body['pack_id'];
        $tarif = strtolower(trim((string) ($body['tarification'] ?? 'mensuel')));
        if (!in_array($tarif, ['mensuel', 'annuel', 'trimestriel'], true)) {
            Response::error('Tarification invalide', 422);
        }
        $statut = strtolower(trim((string) ($body['statut'] ?? 'brouillon')));
        if (!in_array($statut, ['actif', 'suspendu', 'expire', 'brouillon'], true)) {
            $statut = 'brouillon';
        }

        $taxePct = array_key_exists('taxe_est_pourcent', $body)
            ? (bool) $body['taxe_est_pourcent']
            : true;
        $remPct = array_key_exists('remise_est_pourcent', $body)
            ? (bool) $body['remise_est_pourcent']
            : false;
        $taxeVal = (float) ($body['taxe_valeur'] ?? 0);
        $remVal = (float) ($body['remise_valeur'] ?? 0);

        $pdo = Database::pdo();
        $pSt = $pdo->prepare('SELECT id, prix FROM packs WHERE id = ? LIMIT 1');
        $pSt->execute([$packId]);
        $pack = $pSt->fetch();
        if (!$pack) {
            Response::error('Frais / pack introuvable', 404);
        }
        $base = (float) $pack['prix'];

        $eSt = $pdo->prepare('SELECT id FROM etudiants WHERE id = ? LIMIT 1');
        $eSt->execute([$etudiantId]);
        if (!$eSt->fetch()) {
            Response::error('Étudiant introuvable', 404);
        }

        $annee = trim((string) ($body['annee_academique'] ?? ''));
        if ($annee === '') {
            $annee = $this->currentSchoolYear($pdo);
        }

        $tot = $this->computeTotals($base, $taxePct, $taxeVal, $remPct, $remVal);
        $remarque = trim((string) ($body['remarque'] ?? ''));

        $ins = $pdo->prepare(
            'INSERT INTO abonnements_scolaires (
                etudiant_id, pack_id, annee_academique, tarification, statut,
                taxe_est_pourcent, taxe_valeur, remise_est_pourcent, remise_valeur,
                sous_total, montant_taxe, montant_remise, total, remarque
            ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)'
        );
        $ins->execute([
            $etudiantId,
            $packId,
            $annee,
            $tarif,
            $statut,
            $taxePct ? 1 : 0,
            $taxeVal,
            $remPct ? 1 : 0,
            $remVal,
            $tot['sous_total'],
            $tot['montant_taxe'],
            $tot['montant_remise'],
            $tot['total'],
            $remarque === '' ? null : $remarque,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('Identifiant invalide', 422);
        }
        $body = $request->json();
        $pdo = Database::pdo();
        $cur = $pdo->prepare('SELECT * FROM abonnements_scolaires WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $cur->execute([$id]);
        $row = $cur->fetch();
        if (!$row) {
            Response::error('Abonnement introuvable', 404);
        }

        $etudiantId = isset($body['etudiant_id']) ? (int) $body['etudiant_id'] : (int) $row['etudiant_id'];
        $packId = isset($body['pack_id']) ? (int) $body['pack_id'] : (int) $row['pack_id'];
        $tarif = isset($body['tarification'])
            ? strtolower(trim((string) $body['tarification']))
            : (string) $row['tarification'];
        if (!in_array($tarif, ['mensuel', 'annuel', 'trimestriel'], true)) {
            Response::error('Tarification invalide', 422);
        }
        $statut = isset($body['statut'])
            ? strtolower(trim((string) $body['statut']))
            : (string) $row['statut'];
        if (!in_array($statut, ['actif', 'suspendu', 'expire', 'brouillon'], true)) {
            $statut = (string) $row['statut'];
        }

        $taxePct = isset($body['taxe_est_pourcent']) ? (bool) $body['taxe_est_pourcent'] : (bool) $row['taxe_est_pourcent'];
        $remPct = isset($body['remise_est_pourcent']) ? (bool) $body['remise_est_pourcent'] : (bool) $row['remise_est_pourcent'];
        $taxeVal = isset($body['taxe_valeur']) ? (float) $body['taxe_valeur'] : (float) $row['taxe_valeur'];
        $remVal = isset($body['remise_valeur']) ? (float) $body['remise_valeur'] : (float) $row['remise_valeur'];
        $annee = isset($body['annee_academique'])
            ? trim((string) $body['annee_academique'])
            : (string) $row['annee_academique'];
        $remarque = array_key_exists('remarque', $body)
            ? trim((string) $body['remarque'])
            : (string) ($row['remarque'] ?? '');

        $pSt = $pdo->prepare('SELECT prix FROM packs WHERE id = ? LIMIT 1');
        $pSt->execute([$packId]);
        $pr = $pSt->fetch();
        if (!$pr) {
            Response::error('Pack introuvable', 404);
        }
        $base = (float) $pr['prix'];
        $tot = $this->computeTotals($base, $taxePct, $taxeVal, $remPct, $remVal);

        $eSt = $pdo->prepare('SELECT id FROM etudiants WHERE id = ? LIMIT 1');
        $eSt->execute([$etudiantId]);
        if (!$eSt->fetch()) {
            Response::error('Étudiant introuvable', 404);
        }

        $pdo->prepare(
            'UPDATE abonnements_scolaires SET
                etudiant_id = ?, pack_id = ?, annee_academique = ?, tarification = ?, statut = ?,
                taxe_est_pourcent = ?, taxe_valeur = ?, remise_est_pourcent = ?, remise_valeur = ?,
                sous_total = ?, montant_taxe = ?, montant_remise = ?, total = ?, remarque = ?
             WHERE id = ?'
        )->execute([
            $etudiantId,
            $packId,
            $annee,
            $tarif,
            $statut,
            $taxePct ? 1 : 0,
            $taxeVal,
            $remPct ? 1 : 0,
            $remVal,
            $tot['sous_total'],
            $tot['montant_taxe'],
            $tot['montant_remise'],
            $tot['total'],
            $remarque === '' ? null : $remarque,
            $id,
        ]);
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE abonnements_scolaires SET deleted_at = NOW() WHERE id = ? AND deleted_at IS NULL');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Abonnement introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function restore(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE abonnements_scolaires SET deleted_at = NULL WHERE id = ? AND deleted_at IS NOT NULL');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Abonnement introuvable', 404);
        }
        Response::success(['restored' => true]);
    }
}
