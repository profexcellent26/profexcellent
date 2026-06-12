<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use TCPDF;

final class RapportController
{
    public function listEtudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT r.*, CONCAT(u.nom, " ", u.prenom) AS enseignant_nom
             FROM rapports r
             INNER JOIN enseignants e ON e.id = r.enseignant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE r.etudiant_id = ?
             ORDER BY r.created_at DESC'
        );
        $st->execute([$id]);
        Response::success(['rapports' => $st->fetchAll()]);
    }

    public function createEtudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'periode' => 'required|min:3',
            'contenu_markdown' => 'required|min:5',
        ]);
        Validator::failIfAny($errors);
        $userId = (int) ($request->user->sub ?? 0);

        $pdo = Database::pdo();
        $ens = $pdo->prepare('SELECT id FROM enseignants WHERE user_id = ? LIMIT 1');
        $ens->execute([$userId]);
        $enseignantId = (int) ($ens->fetchColumn() ?: 0);
        if ($enseignantId <= 0) {
            Response::error('Profil enseignant introuvable', 403);
        }

        $fullContent = (string) $body['contenu_markdown']
            . "\n\n### Commentaire Prof\n" . (string) ($body['commentaire_prof'] ?? '')
            . "\n\n### Recommandations\n" . (string) ($body['recommandations'] ?? '');

        $st = $pdo->prepare(
            'INSERT INTO rapports (etudiant_id, enseignant_id, periode, contenu_markdown, pdf_url, envoye, created_at)
             VALUES (?, ?, ?, ?, NULL, 0, NOW())'
        );
        $st->execute([$id, $enseignantId, (string) $body['periode'], $fullContent]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'periode' => 'required|min:3',
            'contenu_markdown' => 'required|min:5',
        ]);
        Validator::failIfAny($errors);
        $fullContent = (string) $body['contenu_markdown']
            . "\n\n### Commentaire Prof\n" . (string) ($body['commentaire_prof'] ?? '')
            . "\n\n### Recommandations\n" . (string) ($body['recommandations'] ?? '');
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE rapports SET periode = ?, contenu_markdown = ? WHERE id = ?');
        $st->execute([(string) $body['periode'], $fullContent, $id]);
        if ($st->rowCount() === 0) {
            Response::error('Rapport introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function pdfEtudiant(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $student = $pdo->prepare(
            'SELECT e.id, e.numero_etudiant, e.niveau_scolaire, u.nom, u.prenom, u.photo
             FROM etudiants e INNER JOIN users u ON u.id = e.user_id
             WHERE e.id = ? LIMIT 1'
        );
        $student->execute([$id]);
        $s = $student->fetch();
        if (!$s) {
            Response::error('Étudiant introuvable', 404);
        }

        $r = $pdo->prepare('SELECT * FROM rapports WHERE etudiant_id = ? ORDER BY created_at DESC LIMIT 1');
        $r->execute([$id]);
        $rapport = $r->fetch();
        if (!$rapport) {
            Response::error('Aucun rapport pour cet étudiant', 404);
        }

        $presence = $pdo->prepare(
            'SELECT
                SUM(CASE WHEN p.statut="present" THEN 1 ELSE 0 END) AS pr,
                COUNT(p.id) AS total
             FROM presences p
             INNER JOIN seances s ON s.id = p.seance_id
             WHERE p.etudiant_id = ? AND MONTH(s.date)=MONTH(CURDATE()) AND YEAR(s.date)=YEAR(CURDATE())'
        );
        $presence->execute([$id]);
        $pr = $presence->fetch() ?: ['pr' => 0, 'total' => 0];
        $presencePct = ((int) $pr['total']) > 0 ? round(((int) $pr['pr'] * 100) / (int) $pr['total'], 2) : 0;

        $pay = $pdo->prepare('SELECT statut FROM paiements WHERE etudiant_id = ? ORDER BY annee DESC, mois DESC, id DESC LIMIT 1');
        $pay->execute([$id]);
        $payStatus = (string) ($pay->fetchColumn() ?: 'attente');

        $pdf = new TCPDF('P', 'mm', 'A4', true, 'UTF-8', false);
        $pdf->SetMargins(14, 14, 14);
        $pdf->AddPage();
        $html = '<h1 style="color:#4F46E5;">ProfExcellent — Rapport Étudiant</h1>'
            . '<p><b>Étudiant:</b> ' . htmlspecialchars($s['nom'] . ' ' . $s['prenom']) . '</p>'
            . '<p><b>N°:</b> ' . htmlspecialchars((string) $s['numero_etudiant']) . '</p>'
            . '<p><b>Niveau:</b> ' . htmlspecialchars((string) $s['niveau_scolaire']) . '</p>'
            . '<p><b>Présence ce mois:</b> ' . $presencePct . '%</p>'
            . '<p><b>Statut paiement:</b> ' . htmlspecialchars($payStatus) . '</p>'
            . '<hr>'
            . '<pre>' . htmlspecialchars((string) $rapport['contenu_markdown']) . '</pre>'
            . '<p style="margin-top:24px;">Signature enseignant</p>';
        $pdf->writeHTML($html, true, false, true, false, '');
        $bin = $pdf->Output('rapport-etudiant-' . $id . '.pdf', 'S');
        Response::pdf($bin, 'rapport-etudiant-' . $id . '.pdf');
    }

    public function envoyer(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT etudiant_id FROM rapports WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $etudiantId = (int) ($st->fetchColumn() ?: 0);
        if ($etudiantId <= 0) {
            Response::error('Rapport introuvable', 404);
        }

        $u = $pdo->prepare(
            'SELECT u.id FROM etudiants e INNER JOIN users u ON u.id = e.user_id WHERE e.id = ? LIMIT 1'
        );
        $u->execute([$etudiantId]);
        $userId = (int) ($u->fetchColumn() ?: 0);
        if ($userId > 0) {
            $ins = $pdo->prepare(
                'INSERT INTO notifications (user_id, titre, corps, type, lu, created_at) VALUES (?, ?, ?, ?, 0, NOW())'
            );
            $ins->execute([$userId, 'Nouveau rapport disponible', 'Votre rapport mensuel est prêt.', 'rapport']);
        }
        $pdo->prepare('UPDATE rapports SET envoye = 1 WHERE id = ?')->execute([$id]);
        Response::success(['sent' => true]);
    }
}
