<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use PhpOffice\PhpSpreadsheet\Spreadsheet;
use PhpOffice\PhpSpreadsheet\Style\Fill;
use PhpOffice\PhpSpreadsheet\Writer\Xlsx;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use TCPDF;

final class ExportController
{
    public function etudiantsPdf(Request $request): void
    {
        $rows = $this->fetchEtudiants($request);
        $pdf = $this->newPdf('Export étudiants');
        $html = '<h2>Liste des étudiants</h2><table border="1" cellpadding="4"><tr style="background-color:#EDE9FE;">
            <th>N°</th><th>Nom</th><th>Niveau</th><th>Groupe</th><th>Matières</th><th>Inscription</th><th>Statut</th></tr>';
        foreach ($rows as $r) {
            $html .= '<tr><td>' . $this->esc($r['numero_etudiant']) . '</td><td>' . $this->esc($r['nom']) . '</td><td>' . $this->esc($r['niveau_scolaire']) . '</td><td>' . $this->esc($r['groupe_nom']) . '</td><td>' . $this->esc($r['matieres']) . '</td><td>' . $this->esc($r['date_inscription']) . '</td><td>' . $this->esc($r['status']) . '</td></tr>';
        }
        $html .= '</table>';
        $pdf->writeHTML($html);
        $this->logExport($request, 'etudiants_pdf');
        Response::pdf($pdf->Output('etudiants.pdf', 'S'), 'etudiants.pdf');
    }

    public function etudiantsExcel(Request $request): void
    {
        $rows = $this->fetchEtudiants($request);
        $this->xlsxDownload(
            'etudiants.xlsx',
            ['N°', 'Nom', 'Niveau', 'Groupe', 'Matières', 'Inscription', 'Statut'],
            array_map(static fn ($r) => [$r['numero_etudiant'], $r['nom'], $r['niveau_scolaire'], $r['groupe_nom'], $r['matieres'], $r['date_inscription'], $r['status']], $rows),
            $request,
            'etudiants_excel'
        );
    }

    public function paiementsPdf(Request $request): void
    {
        $rows = $this->fetchPaiements($request);
        $summary = $this->paiementSummary($rows);
        $pdf = $this->newPdf('Export paiements');
        $html = '<h2>Rapport paiements mensuel</h2><p><strong>Total dû:</strong> ' . $summary['du'] . ' MAD | <strong>Collecté:</strong> ' . $summary['collecte'] . ' MAD | <strong>Retard:</strong> ' . $summary['retard'] . '</p>';
        $html .= '<table border="1" cellpadding="4"><tr style="background-color:#EDE9FE;"><th>Nom</th><th>Montant</th><th>Statut</th><th>Date</th></tr>';
        foreach ($rows as $r) {
            $html .= '<tr><td>' . $this->esc($r['nom']) . '</td><td>' . $this->esc($r['montant_paye']) . '</td><td>' . $this->esc($r['statut']) . '</td><td>' . $this->esc($r['date_paiement']) . '</td></tr>';
        }
        $html .= '</table>';
        $pdf->writeHTML($html);
        $this->logExport($request, 'paiements_pdf');
        Response::pdf($pdf->Output('paiements.pdf', 'S'), 'paiements.pdf');
    }

    public function paiementsExcel(Request $request): void
    {
        $rows = $this->fetchPaiements($request);
        $this->xlsxDownload(
            'paiements.xlsx',
            ['Nom', 'Montant', 'Statut', 'Date'],
            array_map(static fn ($r) => [$r['nom'], $r['montant_paye'], $r['statut'], $r['date_paiement']], $rows),
            $request,
            'paiements_excel'
        );
    }

    public function presencesPdf(Request $request): void
    {
        $rows = $this->fetchPresencesMatrix($request);
        $pdf = $this->newPdf('Export présences');
        $html = '<h2>Tableau présences mensuel</h2><table border="1" cellpadding="3"><tr style="background-color:#EDE9FE;"><th>Étudiant</th><th>Données</th></tr>';
        foreach ($rows as $r) {
            $html .= '<tr><td>' . $this->esc($r['nom']) . '</td><td>' . $this->esc($r['resume']) . '</td></tr>';
        }
        $html .= '</table><p>P=Présent (vert), A=Absent (rouge), R=Retard (jaune)</p>';
        $pdf->writeHTML($html);
        $this->logExport($request, 'presences_pdf');
        Response::pdf($pdf->Output('presences.pdf', 'S'), 'presences.pdf');
    }

    public function presencesExcel(Request $request): void
    {
        $rows = $this->fetchPresencesMatrix($request);
        $this->xlsxDownload(
            'presences.xlsx',
            ['Étudiant', 'Résumé'],
            array_map(static fn ($r) => [$r['nom'], $r['resume']], $rows),
            $request,
            'presences_excel'
        );
    }

    public function depensesPdf(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $stDep = $pdo->prepare('SELECT COALESCE(SUM(montant),0) AS total FROM depenses WHERE MONTH(date)=? AND YEAR(date)=?');
        $stDep->execute([$mois, $annee]);
        $totalDep = (float) $stDep->fetchColumn();
        $stRev = $pdo->prepare('SELECT COALESCE(SUM(montant_paye),0) AS total FROM paiements WHERE mois=? AND annee=?');
        $stRev->execute([$mois, $annee]);
        $totalRev = (float) $stRev->fetchColumn();
        $benef = $totalRev - $totalDep;

        $stCat = $pdo->prepare(
            'SELECT categorie, COALESCE(SUM(montant),0) AS total FROM depenses WHERE MONTH(date)=? AND YEAR(date)=? GROUP BY categorie ORDER BY total DESC'
        );
        $stCat->execute([$mois, $annee]);
        $cats = $stCat->fetchAll();
        $catTotal = $totalDep > 0 ? $totalDep : 1.0;

        $stRows = $pdo->prepare(
            'SELECT date, categorie, description, montant FROM depenses WHERE MONTH(date)=? AND YEAR(date)=? ORDER BY date DESC, id DESC'
        );
        $stRows->execute([$mois, $annee]);
        $rows = $stRows->fetchAll();

        $pdf = $this->newPdf('Rapport des dépenses');
        $title = 'Rapport des Dépenses — ' . sprintf('%02d/%04d', $mois, $annee);
        $html = '<h2 style="color:#1E40AF;text-align:center;">' . $this->esc($title) . '</h2>';
        $html .= '<table border="0" cellpadding="8" cellspacing="0" width="100%"><tr>';
        $html .= '<td width="33%" style="border:1px solid #E5E7EB;background:#F9FAFB;"><strong>Bénéfice net</strong><br/>' . number_format($benef, 2) . ' DH</td>';
        $html .= '<td width="33%" style="border:1px solid #E5E7EB;background:#F9FAFB;"><strong>Revenus</strong><br/>' . number_format($totalRev, 2) . ' DH</td>';
        $html .= '<td width="33%" style="border:1px solid #E5E7EB;background:#F9FAFB;"><strong>Dépenses</strong><br/>' . number_format($totalDep, 2) . ' DH</td>';
        $html .= '</tr></table><br/>';

        $html .= '<h3 style="color:#1E40AF;">Par catégorie</h3><table border="1" cellpadding="4" width="100%"><tr style="background:#EDE9FE;"><th>Catégorie</th><th>Montant (DH)</th><th>%</th></tr>';
        foreach ($cats as $c) {
            $t = (float) ($c['total'] ?? 0);
            $pct = round(100 * $t / $catTotal, 1);
            $html .= '<tr><td>' . $this->esc($c['categorie']) . '</td><td>' . number_format($t, 2) . '</td><td>' . $this->esc((string) $pct) . '</td></tr>';
        }
        $html .= '</table><br/>';

        $html .= '<h3 style="color:#1E40AF;">Liste des dépenses</h3><table border="1" cellpadding="4" width="100%"><tr style="background:#EDE9FE;"><th>Date</th><th>Catégorie</th><th>Description</th><th>Montant (DH)</th></tr>';
        foreach ($rows as $r) {
            $html .= '<tr><td>' . $this->esc($r['date']) . '</td><td>' . $this->esc($r['categorie']) . '</td><td>' . $this->esc($r['description'] ?? '') . '</td><td>' . number_format((float) ($r['montant'] ?? 0), 2) . '</td></tr>';
        }
        $html .= '</table>';

        $pdf->writeHTML($html);
        $this->logExport($request, 'depenses_pdf');
        Response::pdf($pdf->Output('depenses.pdf', 'S'), 'depenses.pdf');
    }

    public function rapportGeneralPdf(Request $request): void
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $stats = [
            'etudiants' => (int) $pdo->query("SELECT COUNT(*) FROM etudiants WHERE status='actif'")->fetchColumn(),
            'enseignants' => (int) $pdo->query('SELECT COUNT(*) FROM enseignants')->fetchColumn(),
        ];
        $p = $this->fetchPaiements($request);
        $pSummary = $this->paiementSummary($p);
        $top = $pdo->query(
            "SELECT CONCAT(u.nom,' ',u.prenom) AS nom, COUNT(*) AS presents
             FROM presences pr
             INNER JOIN etudiants e ON e.id=pr.etudiant_id
             INNER JOIN users u ON u.id=e.user_id
             INNER JOIN seances s ON s.id=pr.seance_id
             WHERE pr.statut='present' AND MONTH(s.date)=" . $mois . ' AND YEAR(s.date)=' . $annee . '
             GROUP BY e.id, nom ORDER BY presents DESC LIMIT 5'
        )->fetchAll();
        $retard = $pdo->prepare(
            'SELECT CONCAT(u.nom," ",u.prenom) AS nom
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ? AND p.statut IN ("retard","attente")'
        );
        $retard->execute([$mois, $annee]);
        $pdf = $this->newPdf('Rapport général');
        $html = '<h2>Rapport général centre</h2><p><strong>Étudiants actifs:</strong> ' . $stats['etudiants'] . '<br><strong>Enseignants:</strong> ' . $stats['enseignants'] . '</p>';
        $html .= '<h3>Paiements</h3><p>Total dû: ' . $pSummary['du'] . ' | Collecté: ' . $pSummary['collecte'] . ' | Retard: ' . $pSummary['retard'] . '</p>';
        $html .= '<h3>Top présence</h3><ul>';
        foreach ($top as $t) {
            $html .= '<li>' . $this->esc($t['nom']) . ' (' . $this->esc($t['presents']) . ')</li>';
        }
        $html .= '</ul><h3>Étudiants en retard</h3><ul>';
        foreach ($retard->fetchAll() as $r) {
            $html .= '<li>' . $this->esc($r['nom']) . '</li>';
        }
        $html .= '</ul>';
        $pdf->writeHTML($html);
        $this->logExport($request, 'rapport_general_pdf');
        Response::pdf($pdf->Output('rapport-general.pdf', 'S'), 'rapport-general.pdf');
    }

    /** @return list<array<string,mixed>> */
    private function fetchEtudiants(Request $request): array
    {
        $pdo = Database::pdo();
        $where = ['1=1'];
        $params = [];
        $niveauId = (int) ($request->query['niveau_id'] ?? 0);
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        $statut = trim((string) ($request->query['statut'] ?? ''));
        if ($niveauId > 0) {
            $where[] = 'ns.id = ?';
            $params[] = $niveauId;
        }
        if ($groupeId > 0) {
            $where[] = 'e.groupe_id = ?';
            $params[] = $groupeId;
        }
        if (in_array($statut, ['actif', 'parti'], true)) {
            $where[] = 'e.status = ?';
            $params[] = $statut;
        }
        $st = $pdo->prepare(
            'SELECT
                e.numero_etudiant, CONCAT(u.nom," ",u.prenom) AS nom, e.niveau_scolaire, COALESCE(g.nom,"-") AS groupe_nom,
                COALESCE(GROUP_CONCAT(DISTINCT m.nom SEPARATOR ", "),"-") AS matieres, e.date_inscription, e.status
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN groupes g ON g.id = e.groupe_id
             LEFT JOIN etudiant_matieres em ON em.etudiant_id = e.id
             LEFT JOIN matieres m ON m.id = em.matiere_id
             LEFT JOIN niveaux_scolaires ns ON ns.nom_fr = e.niveau_scolaire
             WHERE ' . implode(' AND ', $where) . '
             GROUP BY e.id, e.numero_etudiant, nom, e.niveau_scolaire, groupe_nom, e.date_inscription, e.status
             ORDER BY nom ASC'
        );
        $st->execute($params);
        return $st->fetchAll();
    }

    /** @return list<array<string,mixed>> */
    private function fetchPaiements(Request $request): array
    {
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT CONCAT(u.nom," ",u.prenom) AS nom, p.montant_du, p.montant_paye, p.statut, p.date_paiement
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.mois = ? AND p.annee = ?
             ORDER BY nom ASC'
        );
        $st->execute([$mois, $annee]);
        return $st->fetchAll();
    }

    /** @return array{du:string,collecte:string,retard:int} */
    private function paiementSummary(array $rows): array
    {
        $du = 0.0;
        $collecte = 0.0;
        $retard = 0;
        foreach ($rows as $r) {
            $du += (float) ($r['montant_du'] ?? 0);
            $collecte += (float) ($r['montant_paye'] ?? 0);
            if (in_array((string) ($r['statut'] ?? ''), ['retard', 'attente'], true)) {
                $retard++;
            }
        }
        return ['du' => number_format($du, 2), 'collecte' => number_format($collecte, 2), 'retard' => $retard];
    }

    /** @return list<array<string,mixed>> */
    private function fetchPresencesMatrix(Request $request): array
    {
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        $mois = (int) ($request->query['mois'] ?? date('n'));
        $annee = (int) ($request->query['annee'] ?? date('Y'));
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT CONCAT(u.nom, " ", u.prenom) AS nom,
                GROUP_CONCAT(CONCAT(DAY(s.date), ":", UPPER(LEFT(p.statut,1))) ORDER BY s.date SEPARATOR " | ") AS resume
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN presences p ON p.etudiant_id = e.id
             LEFT JOIN seances s ON s.id = p.seance_id AND MONTH(s.date)=? AND YEAR(s.date)=?
             WHERE (? = 0 OR e.groupe_id = ?)
             GROUP BY e.id, nom
             ORDER BY nom ASC'
        );
        $st->execute([$mois, $annee, $groupeId, $groupeId]);
        return $st->fetchAll();
    }

    private function newPdf(string $title): TCPDF
    {
        $pdf = new TCPDF('P', 'mm', 'A4', true, 'UTF-8', false);
        $pdf->SetCreator('ProfExcellent');
        $pdf->SetAuthor('ProfExcellent');
        $pdf->SetTitle($title);
        $pdf->SetMargins(12, 18, 12);
        $pdf->setFooterMargin(10);
        $pdf->setPrintHeader(false);
        $pdf->setPrintFooter(false);
        $pdf->AddPage();
        $pdf->SetFont('helvetica', '', 10);
        $pdf->writeHTML('<h1 style="color:#4F46E5;">ProfExcellent</h1><p>Généré le ' . date('d/m/Y H:i') . '</p>');
        return $pdf;
    }

    /** @param list<string> $headers @param list<list<mixed>> $rows */
    private function xlsxDownload(string $filename, array $headers, array $rows, Request $request, string $type): void
    {
        $sheet = new Spreadsheet();
        $ws = $sheet->getActiveSheet();
        $col = 'A';
        foreach ($headers as $h) {
            $ws->setCellValue($col . '1', $h);
            $col++;
        }
        $ws->getStyle('A1:' . chr(ord('A') + count($headers) - 1) . '1')->getFill()->setFillType(Fill::FILL_SOLID)->getStartColor()->setARGB('FF4F46E5');
        $ws->getStyle('A1:' . chr(ord('A') + count($headers) - 1) . '1')->getFont()->getColor()->setARGB('FFFFFFFF');
        $r = 2;
        foreach ($rows as $line) {
            $c = 'A';
            foreach ($line as $cell) {
                $ws->setCellValue($c . $r, (string) $cell);
                $c++;
            }
            $r++;
        }
        foreach (range('A', chr(ord('A') + count($headers) - 1)) as $colName) {
            $ws->getColumnDimension($colName)->setAutoSize(true);
        }
        $writer = new Xlsx($sheet);
        ob_start();
        $writer->save('php://output');
        $bin = (string) ob_get_clean();
        $this->logExport($request, $type);
        http_response_code(200);
        header('Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        header('Content-Disposition: attachment; filename="' . $filename . '"');
        header('Content-Length: ' . strlen($bin));
        echo $bin;
        exit;
    }

    private function logExport(Request $request, string $type): void
    {
        try {
            $pdo = Database::pdo();
            $st = $pdo->prepare('INSERT INTO export_logs (type, filtres_json, genere_par, created_at) VALUES (?, ?, ?, NOW())');
            $st->execute([$type, json_encode($request->query, JSON_UNESCAPED_UNICODE), (int) ($request->user->sub ?? 0)]);
        } catch (\Throwable) {
        }
    }

    private function esc(mixed $v): string
    {
        return htmlspecialchars((string) $v, ENT_QUOTES, 'UTF-8');
    }
}
