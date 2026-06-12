<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use TCPDF;

final class PaiementController
{
    public function index(Request $request): void
    {
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $mois = isset($request->query['mois']) ? (int) $request->query['mois'] : null;
        $annee = isset($request->query['annee']) ? (int) $request->query['annee'] : null;
        $statut = trim((string) ($request->query['statut'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($mois !== null && $mois >= 1 && $mois <= 12) {
            $where[] = 'p.mois = ?';
            $params[] = $mois;
        }
        if ($annee !== null && $annee > 2000) {
            $where[] = 'p.annee = ?';
            $params[] = $annee;
        }
        if (in_array($statut, ['paye', 'attente', 'partiel', 'retard'], true)) {
            $where[] = 'p.statut = ?';
            $params[] = $statut;
        }
        $whereSql = implode(' AND ', $where);

        $pdo = Database::pdo();
        $count = $pdo->prepare("SELECT COUNT(*) FROM paiements p WHERE {$whereSql}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();

        $sql = "SELECT
                p.*,
                e.numero_etudiant,
                CONCAT(u.nom, ' ', u.prenom) AS etudiant_nom,
                e.niveau_scolaire,
                g.nom AS groupe_nom
            FROM paiements p
            INNER JOIN etudiants e ON e.id = p.etudiant_id
            INNER JOIN users u ON u.id = e.user_id
            LEFT JOIN groupes g ON g.id = e.groupe_id
            WHERE {$whereSql}
            ORDER BY p.annee DESC, p.mois DESC, p.id DESC
            LIMIT {$perPage} OFFSET {$offset}";
        $st = $pdo->prepare($sql);
        $st->execute($params);
        $items = $st->fetchAll();

        Response::successList($items, [
            'current_page' => $page,
            'last_page' => max(1, (int) ceil($total / $perPage)),
            'total' => $total,
        ]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM paiements WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $p = $st->fetch();
        if (!$p) {
            Response::error('Paiement introuvable', 404);
        }
        Response::success(['paiement' => $p]);
    }

    public function store(Request $request): void
    {
        $this->upsert($request, null);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $this->upsert($request, $id);
    }

    public function etudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM paiements WHERE etudiant_id = ? ORDER BY annee DESC, mois DESC');
        $st->execute([$id]);
        Response::success(['paiements' => $st->fetchAll()]);
    }

    public function mois(Request $request): void
    {
        $mois = (int) ($request->routeParams['mois'] ?? 0);
        $annee = (int) ($request->routeParams['annee'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                p.*,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom,
                e.numero_etudiant
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ?
             ORDER BY etudiant_nom ASC'
        );
        $st->execute([$mois, $annee]);
        Response::success(['paiements' => $st->fetchAll()]);
    }

    public function recuPdf(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                p.*,
                e.numero_etudiant, e.niveau_scolaire,
                g.nom AS groupe_nom,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN groupes g ON g.id = e.groupe_id
             WHERE p.id = ?
             LIMIT 1'
        );
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Paiement introuvable', 404);
        }

        $pdf = new TCPDF('P', 'mm', 'A4', true, 'UTF-8', false);
        $pdf->SetCreator('ProfExcellent');
        $pdf->SetAuthor('ProfExcellent');
        $pdf->SetTitle('Reçu paiement ' . $row['recu_number']);
        $pdf->SetMargins(15, 15, 15);
        $pdf->AddPage();
        $html = $this->buildReceiptHtml($row);
        $pdf->writeHTML($html, true, false, true, false, '');
        $bin = $pdf->Output('recu-' . $row['recu_number'] . '.pdf', 'S');
        Response::pdf($bin, 'recu-' . $row['recu_number'] . '.pdf');
    }

    public function rapportMensuel(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                COUNT(*) AS total_paiements,
                SUM(montant_du) AS total_du,
                SUM(montant_paye) AS total_paye,
                SUM(CASE WHEN statut = "retard" THEN 1 ELSE 0 END) AS total_retard
             FROM paiements
             WHERE mois = ? AND annee = ?'
        );
        $st->execute([$mois, $annee]);
        $summary = $st->fetch() ?: [];

        $items = $pdo->prepare(
            'SELECT p.*, e.numero_etudiant, CONCAT(u.nom, " ", u.prenom) AS etudiant_nom
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ?
             ORDER BY p.statut DESC, etudiant_nom ASC'
        );
        $items->execute([$mois, $annee]);
        Response::success([
            'mois' => $mois,
            'annee' => $annee,
            'summary' => $summary,
            'items' => $items->fetchAll(),
        ]);
    }

    private function upsert(Request $request, ?int $id): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'etudiant_id' => 'required|int',
            'mois' => 'required|int',
            'annee' => 'required|int',
            'montant_du' => 'required|min:1',
            'montant_paye' => 'required|min:1',
            'date_paiement' => 'required|min:8',
        ]);
        Validator::failIfAny($errors);
        $etudiantId = (int) $body['etudiant_id'];
        $mois = (int) $body['mois'];
        $annee = (int) $body['annee'];
        $montantDu = (float) $body['montant_du'];
        $montantPaye = (float) $body['montant_paye'];
        $datePaiement = (string) $body['date_paiement'];
        $mode = trim((string) ($body['mode_paiement'] ?? 'Espèces'));
        $notes = trim((string) ($body['notes'] ?? ''));
        $statut = $this->computeStatus($mois, $annee, $montantDu, $montantPaye);

        $pdo = Database::pdo();
        if ($id === null) {
            $recu = $this->nextReceiptNumber($pdo, $annee);
            $st = $pdo->prepare(
                'INSERT INTO paiements
                 (etudiant_id, mois, annee, montant_du, montant_paye, date_paiement, statut, recu_number, mode_paiement, notes, created_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
            );
            $st->execute([
                $etudiantId, $mois, $annee, $montantDu, $montantPaye, $datePaiement, $statut, $recu, $mode, $notes,
            ]);
            Response::success(['id' => (int) $pdo->lastInsertId(), 'recu_number' => $recu], 201);
        }

        $st = $pdo->prepare(
            'UPDATE paiements
             SET etudiant_id = ?, mois = ?, annee = ?, montant_du = ?, montant_paye = ?, date_paiement = ?, statut = ?, mode_paiement = ?, notes = ?
             WHERE id = ?'
        );
        $st->execute([
            $etudiantId, $mois, $annee, $montantDu, $montantPaye, $datePaiement, $statut, $mode, $notes, $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Paiement introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    private function computeStatus(int $mois, int $annee, float $montantDu, float $montantPaye): string
    {
        if ($montantPaye >= $montantDu) {
            return 'paye';
        }
        if ($montantPaye > 0.0) {
            return 'partiel';
        }
        $limit = strtotime(sprintf('%04d-%02d-05', $annee, $mois));
        if ($limit !== false && time() > $limit) {
            return 'retard';
        }
        return 'attente';
    }

    private function nextReceiptNumber(\PDO $pdo, int $annee): string
    {
        $prefix = 'REC-' . $annee . '-';
        $st = $pdo->prepare('SELECT recu_number FROM paiements WHERE recu_number LIKE ? ORDER BY id DESC LIMIT 1');
        $st->execute([$prefix . '%']);
        $last = (string) ($st->fetchColumn() ?: '');
        $seq = 1;
        if ($last !== '') {
            $parts = explode('-', $last);
            $seq = ((int) end($parts)) + 1;
        }
        return sprintf('%s%03d', $prefix, $seq);
    }

    /**
     * @param array<string, mixed> $row
     */
    private function buildReceiptHtml(array $row): string
    {
        $moisNom = [
            1 => 'Janvier', 2 => 'Fevrier', 3 => 'Mars', 4 => 'Avril', 5 => 'Mai', 6 => 'Juin',
            7 => 'Juillet', 8 => 'Aout', 9 => 'Septembre', 10 => 'Octobre', 11 => 'Novembre', 12 => 'Decembre',
        ];
        $m = (int) ($row['mois'] ?? 1);
        $labelMois = ($moisNom[$m] ?? (string) $m) . ' ' . (string) $row['annee'];
        $date = date('d/m/Y', strtotime((string) $row['date_paiement']));
        $safe = static fn (mixed $v): string => htmlspecialchars((string) $v, ENT_QUOTES, 'UTF-8');

        return '
            <h1 style="color:#4F46E5;">ProfExcellent</h1>
            <h2>Recu de paiement</h2>
            <p><strong>Recu N°:</strong> ' . $safe($row['recu_number']) . '</p>
            <p><strong>Etudiant:</strong> ' . $safe($row['etudiant_nom']) . ' (' . $safe($row['numero_etudiant']) . ')</p>
            <p><strong>Niveau:</strong> ' . $safe($row['niveau_scolaire']) . '</p>
            <p><strong>Groupe:</strong> ' . $safe($row['groupe_nom'] ?? '-') . '</p>
            <p><strong>Mois:</strong> ' . $safe($labelMois) . '</p>
            <p><strong>Montant paye:</strong> ' . $safe(number_format((float) $row['montant_paye'], 2)) . ' MAD</p>
            <p><strong>Date paiement:</strong> ' . $safe($date) . '</p>
            <p><strong>Mode:</strong> ' . $safe($row['mode_paiement'] ?? 'Espèces') . '</p>
            <br><br>
            <p>Signature et cachet</p>
        ';
    }
}
