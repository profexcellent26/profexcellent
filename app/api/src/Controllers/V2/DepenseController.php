<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class DepenseController
{
    public function index(Request $request): void
    {
        $pdo = Database::pdo();
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $mois = (int) ($request->query['mois'] ?? 0);
        $annee = (int) ($request->query['annee'] ?? 0);
        $categorie = trim((string) ($request->query['categorie'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($mois >= 1 && $mois <= 12) {
            $where[] = 'MONTH(date) = ?';
            $params[] = $mois;
        }
        if ($annee > 2000) {
            $where[] = 'YEAR(date) = ?';
            $params[] = $annee;
        }
        $cats = ['loyer', 'salaires', 'materiel', 'electricite', 'internet', 'autre', 'frais_employes', 'frais_enseignants'];
        if (in_array($categorie, $cats, true)) {
            $where[] = 'categorie = ?';
            $params[] = $categorie;
        }
        $w = implode(' AND ', $where);
        $c = $pdo->prepare("SELECT COUNT(*) FROM depenses WHERE {$w}");
        $c->execute($params);
        $total = (int) $c->fetchColumn();

        $sql = "SELECT d.*, CONCAT(u.nom, ' ', u.prenom) AS created_by_nom
            FROM depenses d
            LEFT JOIN users u ON u.id = d.created_by
            WHERE {$w}
            ORDER BY d.date DESC, d.id DESC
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
        $st = $pdo->prepare('SELECT * FROM depenses WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Dépense introuvable', 404);
        }
        Response::success(['depense' => $row]);
    }

    public function dashboard(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        if ($mois < 1 || $mois > 12) {
            Response::error('Mois invalide', 422);
        }
        $pdo = Database::pdo();

        $totalDep = $pdo->prepare('SELECT COALESCE(SUM(montant),0) FROM depenses WHERE MONTH(date)=? AND YEAR(date)=?');
        $totalDep->execute([$mois, $annee]);
        $depenses = (float) $totalDep->fetchColumn();

        $totalRev = $pdo->prepare('SELECT COALESCE(SUM(montant_paye),0) FROM paiements WHERE mois=? AND annee=?');
        $totalRev->execute([$mois, $annee]);
        $revenus = (float) $totalRev->fetchColumn();

        $byCat = $pdo->prepare(
            'SELECT categorie, COALESCE(SUM(montant),0) AS total
             FROM depenses
             WHERE MONTH(date)=? AND YEAR(date)=?
             GROUP BY categorie'
        );
        $byCat->execute([$mois, $annee]);
        $rows = $byCat->fetchAll();

        $par = [
            'loyer' => 0.0,
            'electricite' => 0.0,
            'internet' => 0.0,
            'frais_employes' => 0.0,
            'frais_enseignants' => 0.0,
            'autres' => 0.0,
        ];
        foreach ($rows as $row) {
            $cat = (string) ($row['categorie'] ?? '');
            $t = (float) ($row['total'] ?? 0);
            if ($cat === 'salaires') {
                $par['frais_employes'] += $t;
            } elseif ($cat === 'materiel' || $cat === 'autre') {
                $par['autres'] += $t;
            } elseif (isset($par[$cat])) {
                $par[$cat] += $t;
            } else {
                $par['autres'] += $t;
            }
        }

        $stList = $pdo->prepare(
            'SELECT d.*, CONCAT(u.nom, \' \', u.prenom) AS created_by_nom
             FROM depenses d
             LEFT JOIN users u ON u.id = d.created_by
             WHERE MONTH(d.date) = ? AND YEAR(d.date) = ?
             ORDER BY d.date DESC, d.id DESC
             LIMIT 500'
        );
        $stList->execute([$mois, $annee]);
        $liste = $stList->fetchAll();

        $end = new \DateTimeImmutable(sprintf('%04d-%02d-01', $annee, $mois));
        $cur = $end->modify('-5 months');
        $comparaison = [];
        for ($i = 0; $i < 6; $i++) {
            $m = (int) $cur->format('n');
            $y = (int) $cur->format('Y');
            $st = $pdo->prepare(
                'SELECT COALESCE(SUM(montant),0) FROM depenses WHERE MONTH(date) = ? AND YEAR(date) = ?'
            );
            $st->execute([$m, $y]);
            $comparaison[] = [
                'mois' => $m,
                'annee' => $y,
                'total' => round((float) $st->fetchColumn(), 2),
            ];
            $cur = $cur->modify('+1 month');
        }

        Response::success([
            'benefice_net' => round($revenus - $depenses, 2),
            'revenus_mois' => round($revenus, 2),
            'total_depenses' => round($depenses, 2),
            'par_categorie' => $par,
            'comparaison_6_mois' => $comparaison,
            'depenses' => $liste,
            'mois' => $mois,
            'annee' => $annee,
        ]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $catRaw = trim((string) ($body['categorie'] ?? $body['type'] ?? ''));
        $body['categorie'] = $catRaw;
        $errors = Validator::validate($body, [
            'categorie' => 'required|in:loyer,salaires,materiel,electricite,internet,autre,frais_employes,frais_enseignants',
            'montant' => 'required|min:1',
            'date' => 'required|min:8',
        ]);
        Validator::failIfAny($errors);
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'INSERT INTO depenses (categorie, montant, date, description, recu_url, created_by, created_at)
             VALUES (?, ?, ?, ?, ?, ?, NOW())'
        );
        $st->execute([
            (string) $body['categorie'],
            (float) $body['montant'],
            (string) $body['date'],
            (string) ($body['description'] ?? ''),
            (string) ($body['recu_url'] ?? ''),
            $userId > 0 ? $userId : null,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        if (!isset($body['categorie']) && isset($body['type'])) {
            $body['categorie'] = $body['type'];
        }
        $errors = Validator::validate($body, [
            'categorie' => 'required|in:loyer,salaires,materiel,electricite,internet,autre,frais_employes,frais_enseignants',
            'montant' => 'required|min:1',
            'date' => 'required|min:8',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE depenses SET categorie = ?, montant = ?, date = ?, description = ?, recu_url = ? WHERE id = ?'
        );
        $st->execute([
            (string) $body['categorie'],
            (float) $body['montant'],
            (string) $body['date'],
            (string) ($body['description'] ?? ''),
            (string) ($body['recu_url'] ?? ''),
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Dépense introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('DELETE FROM depenses WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Dépense introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function rapport(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();

        $totalDep = $pdo->prepare('SELECT COALESCE(SUM(montant),0) FROM depenses WHERE MONTH(date)=? AND YEAR(date)=?');
        $totalDep->execute([$mois, $annee]);
        $depenses = (float) $totalDep->fetchColumn();

        $totalRev = $pdo->prepare('SELECT COALESCE(SUM(montant_paye),0) FROM paiements WHERE mois=? AND annee=?');
        $totalRev->execute([$mois, $annee]);
        $revenus = (float) $totalRev->fetchColumn();

        $byCat = $pdo->prepare(
            'SELECT categorie, COALESCE(SUM(montant),0) AS total
             FROM depenses
             WHERE MONTH(date)=? AND YEAR(date)=?
             GROUP BY categorie
             ORDER BY total DESC'
        );
        $byCat->execute([$mois, $annee]);

        Response::success([
            'mois' => $mois,
            'annee' => $annee,
            'total_depenses' => $depenses,
            'total_revenus' => $revenus,
            'solde_net' => round($revenus - $depenses, 2),
            'par_categorie' => $byCat->fetchAll(),
        ]);
    }

    /** Totaux des dépenses pour les 6 mois se terminant au mois/année demandés. */
    public function rapportHistorique(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        if ($mois < 1 || $mois > 12) {
            Response::error('Mois invalide', 422);
        }
        $pdo = Database::pdo();
        $end = new \DateTimeImmutable(sprintf('%04d-%02d-01', $annee, $mois));
        $cur = $end->modify('-5 months');
        $points = [];
        for ($i = 0; $i < 6; $i++) {
            $m = (int) $cur->format('n');
            $y = (int) $cur->format('Y');
            $st = $pdo->prepare(
                'SELECT COALESCE(SUM(montant),0) FROM depenses WHERE MONTH(date) = ? AND YEAR(date) = ?'
            );
            $st->execute([$m, $y]);
            $points[] = [
                'mois' => $m,
                'annee' => $y,
                'total_depenses' => round((float) $st->fetchColumn(), 2),
            ];
            $cur = $cur->modify('+1 month');
        }
        Response::success(['points' => $points]);
    }
}
