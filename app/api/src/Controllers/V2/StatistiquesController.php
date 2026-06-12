<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class StatistiquesController
{
    public function adminDashboard(Request $request): void
    {
        $pdo = Database::pdo();
        $m = (int) date('n');
        $y = (int) date('Y');
        $totalEtudiants = (int) $pdo->query("SELECT COUNT(*) FROM etudiants WHERE status='actif'")->fetchColumn();
        $totalEnseignants = (int) $pdo->query('SELECT COUNT(*) FROM enseignants')->fetchColumn();
        $etudiantsPartis = (int) $pdo->query("SELECT COUNT(*) FROM etudiants WHERE status='parti'")->fetchColumn();

        $nouvellesInscriptionsMois = 0;
        try {
            $qIns = $pdo->prepare(
                'SELECT COUNT(*) FROM etudiants WHERE MONTH(date_inscription) = ? AND YEAR(date_inscription) = ?'
            );
            $qIns->execute([$m, $y]);
            $nouvellesInscriptionsMois = (int) $qIns->fetchColumn();
        } catch (\Throwable) {
        }
        $pay = $pdo->prepare(
            'SELECT COALESCE(SUM(montant_paye),0) AS collecte, COALESCE(SUM(montant_du),0) AS attendu
             FROM paiements WHERE mois=? AND annee=?'
        );
        $pay->execute([$m, $y]);
        $p = $pay->fetch() ?: ['collecte' => 0, 'attendu' => 0];
        $attendu = (float) $p['attendu'];
        $collecte = (float) $p['collecte'];
        $taux = $attendu > 0 ? round(($collecte * 100) / $attendu, 2) : 0.0;

        $paiementsPayesCeMois = 0;
        try {
            $qPayes = $pdo->prepare(
                'SELECT COUNT(*) FROM paiements WHERE mois = ? AND annee = ? AND statut = "paye"'
            );
            $qPayes->execute([$m, $y]);
            $paiementsPayesCeMois = (int) $qPayes->fetchColumn();
        } catch (\Throwable) {
        }

        $paiementsNonPayesCeMois = 0;
        try {
            $qNp = $pdo->prepare(
                'SELECT COUNT(*) FROM paiements WHERE mois = ? AND annee = ? AND statut IN ("attente","retard")'
            );
            $qNp->execute([$m, $y]);
            $paiementsNonPayesCeMois = (int) $qNp->fetchColumn();
        } catch (\Throwable) {
        }

        $absencesCeMois = 0;
        try {
            $qAbs = $pdo->prepare(
                'SELECT COUNT(*) FROM presences p
                 INNER JOIN seances s ON s.id = p.seance_id
                 WHERE p.statut = "absent" AND MONTH(s.date) = ? AND YEAR(s.date) = ?'
            );
            $qAbs->execute([$m, $y]);
            $absencesCeMois = (int) $qAbs->fetchColumn();
        } catch (\Throwable) {
        }

        $presence = $pdo->query(
            'SELECT
                SUM(CASE WHEN statut="present" THEN 1 ELSE 0 END) AS pr,
                COUNT(*) AS total
             FROM presences'
        )->fetch() ?: ['pr' => 0, 'total' => 0];
        $presenceTaux = ((int) $presence['total']) > 0 ? round(((int) $presence['pr'] * 100) / (int) $presence['total'], 2) : 0.0;

        $today = date('Y-m-d');
        $seancesAuj = $pdo->prepare('SELECT COUNT(*) FROM seances WHERE date = ?');
        $seancesAuj->execute([$today]);
        $seancesCount = (int) $seancesAuj->fetchColumn();

        $presencesNonMarqueesAujourdhui = 0;
        try {
            $presencesNonMarqueesAujourdhui = (int) $pdo->query(
                'SELECT COUNT(*) FROM seances s
                 WHERE s.date = CURDATE()
                 AND NOT EXISTS (SELECT 1 FROM presences p WHERE p.seance_id = s.id)'
            )->fetchColumn();
        } catch (\Throwable) {
        }

        $seancesAujourdhuiList = [];
        try {
            $sx = $pdo->query(
                'SELECT s.id,
                        TIME_FORMAT(s.heure_debut, "%H:%i") AS heure_debut,
                        TIME_FORMAT(s.heure_fin, "%H:%i") AS heure_fin,
                        g.nom AS groupe_nom,
                        m.nom AS matiere_nom,
                        CONCAT(u.nom, " ", u.prenom) AS enseignant_nom,
                        s.statut
                 FROM seances s
                 INNER JOIN groupes g ON g.id = s.groupe_id
                 INNER JOIN matieres m ON m.id = s.matiere_id
                 INNER JOIN enseignants e ON e.id = s.enseignant_id
                 INNER JOIN users u ON u.id = e.user_id
                 WHERE s.date = CURDATE()
                 ORDER BY s.heure_debut ASC
                 LIMIT 30'
            );
            $seancesAujourdhuiList = $sx ? $sx->fetchAll() : [];
        } catch (\Throwable) {
        }

        $dep = $pdo->prepare('SELECT COALESCE(SUM(montant),0) FROM depenses WHERE MONTH(date)=? AND YEAR(date)=?');
        $dep->execute([$m, $y]);
        $depensesMois = (float) $dep->fetchColumn();

        $rev12 = [];
        for ($i = 11; $i >= 0; $i--) {
            $ts = strtotime("-{$i} month");
            $mm = (int) date('n', $ts);
            $yy = (int) date('Y', $ts);
            $q = $pdo->prepare('SELECT COALESCE(SUM(montant_paye),0) FROM paiements WHERE mois=? AND annee=?');
            $q->execute([$mm, $yy]);
            $rev12[] = [
                'mois' => $mm,
                'annee' => $yy,
                'revenu' => (float) $q->fetchColumn(),
            ];
        }

        $repartition = $pdo->query(
            'SELECT niveau_scolaire AS niveau, COUNT(*) AS total
             FROM etudiants WHERE status="actif"
             GROUP BY niveau_scolaire
             ORDER BY total DESC'
        )->fetchAll();

        $retard = $pdo->prepare(
            'SELECT
                p.id, p.mois, p.annee, p.montant_du, p.montant_paye,
                CONCAT(u.nom, " ", u.prenom) AS etudiant_nom
             FROM paiements p
             INNER JOIN etudiants e ON e.id = p.etudiant_id
             INNER JOIN users u ON u.id = e.user_id
             WHERE p.statut IN ("retard", "attente", "partiel")
             ORDER BY p.annee DESC, p.mois DESC, p.id DESC
             LIMIT 20'
        );
        $retard->execute();

        $range = strtolower(trim((string) ($request->query['range'] ?? 'daily')));
        if (!in_array($range, ['daily', 'monthly', 'yearly'], true)) {
            $range = 'daily';
        }

        $formationsActives = 0;
        $totalInscriptionsFormations = 0;
        $montantTransactionsTotal = 0.0;
        $topFormations = [];
        $topEtudiants = [];
        $topEnseignants = [];
        $chartLabels = [];
        $chartValues = [];
        $chartTotal = 0.0;

        try {
            $formationsActives = (int) $pdo->query(
                "SELECT COUNT(*) FROM formations WHERE statut = 'publie'"
            )->fetchColumn();
        } catch (\Throwable) {
        }
        try {
            $totalInscriptionsFormations = (int) $pdo->query(
                'SELECT COUNT(*) FROM formation_inscriptions'
            )->fetchColumn();
        } catch (\Throwable) {
        }
        try {
            $montantTransactionsTotal = (float) $pdo->query(
                'SELECT COALESCE(SUM(montant_paye), 0) FROM paiements'
            )->fetchColumn();
        } catch (\Throwable) {
        }

        $revenusLms = 0.0;
        try {
            $revenusLms = (float) $pdo->query(
                'SELECT COALESCE(SUM(f.prix), 0) FROM formation_inscriptions fi
                 INNER JOIN formations f ON f.id = fi.formation_id'
            )->fetchColumn();
        } catch (\Throwable) {
        }

        $abonnementsActifs = 0;
        try {
            $abonnementsActifs = (int) $pdo->query(
                'SELECT COUNT(*) FROM etudiants WHERE pack_id IS NOT NULL AND status = "actif"'
            )->fetchColumn();
        } catch (\Throwable) {
        }

        try {
            $tf = $pdo->query(
                'SELECT
                    f.id,
                    f.titre,
                    COALESCE(fc.titre_fr, "") AS categorie_nom,
                    f.prix,
                    CONCAT(u.nom, " ", u.prenom) AS enseignant_nom,
                    (SELECT COUNT(*) FROM formation_inscriptions fi WHERE fi.formation_id = f.id) AS vues
                 FROM formations f
                 LEFT JOIN formation_categories fc ON fc.id = f.categorie_id
                 LEFT JOIN enseignants e ON e.id = f.enseignant_id
                 LEFT JOIN users u ON u.id = e.user_id
                 ORDER BY (SELECT COUNT(*) FROM formation_inscriptions fi2 WHERE fi2.formation_id = f.id) DESC, f.id DESC
                 LIMIT 5'
            );
            $topFormations = $tf ? $tf->fetchAll() : [];
        } catch (\Throwable) {
        }

        try {
            $te = $pdo->query(
                'SELECT
                    u.nom,
                    u.prenom,
                    u.email,
                    COUNT(fi.id) AS buy_courses
                 FROM formation_inscriptions fi
                 INNER JOIN etudiants et ON et.id = fi.etudiant_id
                 INNER JOIN users u ON u.id = et.user_id
                 GROUP BY et.id, u.nom, u.prenom, u.email
                 ORDER BY buy_courses DESC
                 LIMIT 5'
            );
            $topEtudiants = $te ? $te->fetchAll() : [];
        } catch (\Throwable) {
        }

        try {
            $tens = $pdo->query(
                'SELECT
                    e.id,
                    CONCAT(u.nom, " ", u.prenom) AS nom,
                    COUNT(f.id) AS total_courses,
                    0 AS rating_sum,
                    0 AS rating_count
                 FROM enseignants e
                 INNER JOIN users u ON u.id = e.user_id
                 LEFT JOIN formations f ON f.enseignant_id = e.id
                 GROUP BY e.id, u.nom, u.prenom
                 ORDER BY total_courses DESC, e.id ASC
                 LIMIT 5'
            );
            $topEnseignants = $tens ? $tens->fetchAll() : [];
        } catch (\Throwable) {
        }

        if ($range === 'daily') {
            $labels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
            $chartLabels = $labels;
            $vals = array_fill(0, 7, 0);
            try {
                for ($i = 6; $i >= 0; $i--) {
                    $d = date('Y-m-d', strtotime('-' . $i . ' day'));
                    $q = $pdo->prepare('SELECT COUNT(*) FROM seances WHERE date = ?');
                    $q->execute([$d]);
                    $vals[6 - $i] = (int) $q->fetchColumn();
                }
            } catch (\Throwable) {
            }
            $chartValues = $vals;
            $chartTotal = (float) array_sum($vals);
        } elseif ($range === 'monthly') {
            $chartLabels = [];
            $chartValues = [];
            foreach ($rev12 as $row) {
                $chartLabels[] = sprintf('%02d/%d', (int) $row['mois'], (int) $row['annee']);
                $chartValues[] = (float) $row['revenu'];
            }
            $chartTotal = array_sum($chartValues);
        } else {
            $chartLabels = [];
            $chartValues = [];
            for ($y = 4; $y >= 0; $y--) {
                $yy = (int) date('Y') - $y;
                $chartLabels[] = (string) $yy;
                $sum = 0.0;
                try {
                    $qy = $pdo->prepare(
                        'SELECT COALESCE(SUM(montant_paye), 0) FROM paiements WHERE annee = ?'
                    );
                    $qy->execute([$yy]);
                    $sum = (float) $qy->fetchColumn();
                } catch (\Throwable) {
                }
                $chartValues[] = $sum;
            }
            $chartTotal = array_sum($chartValues);
        }

        Response::success([
            'total_etudiants_actifs' => $totalEtudiants,
            'total_enseignants' => $totalEnseignants,
            'etudiants_partis' => $etudiantsPartis,
            'nouvelles_inscriptions_ce_mois' => $nouvellesInscriptionsMois,
            'paiements_ce_mois' => [
                'collecte' => $collecte,
                'attendu' => $attendu,
                'taux' => $taux,
            ],
            'paiements_payes_ce_mois' => $paiementsPayesCeMois,
            'paiements_non_payes_ce_mois' => $paiementsNonPayesCeMois,
            'absences_ce_mois' => $absencesCeMois,
            'taux_presence_moyen' => $presenceTaux,
            'seances_aujourd_hui' => $seancesCount,
            'presences_non_marquees_aujourdhui' => $presencesNonMarqueesAujourdhui,
            'seances_aujourd_hui_list' => $seancesAujourdhuiList,
            'depenses_ce_mois' => $depensesMois,
            'revenus_12_mois' => $rev12,
            'repartition_niveaux' => $repartition,
            'etudiants_retard_paiement' => $retard->fetchAll(),
            'formations_actives' => $formationsActives,
            'total_inscriptions_formations' => $totalInscriptionsFormations,
            'montant_transactions_total' => $montantTransactionsTotal,
            'revenus_lms' => $revenusLms,
            'abonnements_actifs' => $abonnementsActifs,
            'avis_soumis' => 0,
            'chart_range' => $range,
            'chart_line_labels' => $chartLabels,
            'chart_line_values' => $chartValues,
            'chart_line_total' => $chartTotal,
            'donut_students' => $totalEtudiants,
            'donut_teachers' => $totalEnseignants,
            'donut_courses' => $formationsActives,
            'donut_enrollments' => $totalInscriptionsFormations,
            'top_formations' => $topFormations,
            'top_etudiants' => $topEtudiants,
            'top_enseignants' => $topEnseignants,
        ]);
    }

    public function profDashboard(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $ens = $pdo->prepare('SELECT id FROM enseignants WHERE user_id = ? LIMIT 1');
        $ens->execute([$userId]);
        $enseignantId = (int) ($ens->fetchColumn() ?: 0);
        if ($enseignantId <= 0) {
            Response::error('Profil enseignant introuvable', 403);
        }

        $today = date('Y-m-d');
        $q1 = $pdo->prepare('SELECT COUNT(*) FROM seances WHERE enseignant_id = ? AND date = ?');
        $q1->execute([$enseignantId, $today]);
        $seancesToday = (int) $q1->fetchColumn();

        $q2 = $pdo->prepare(
            'SELECT COUNT(DISTINCT e.id)
             FROM etudiants e
             INNER JOIN groupes g ON g.id = e.groupe_id
             WHERE g.enseignant_id = ?'
        );
        $q2->execute([$enseignantId]);
        $etudiantsCount = (int) $q2->fetchColumn();

        $q3 = $pdo->prepare(
            'SELECT s.id, s.date, s.heure_debut, g.nom AS groupe_nom
             FROM seances s
             LEFT JOIN groupes g ON g.id = s.groupe_id
             WHERE s.enseignant_id = ? AND s.date = ?
               AND NOT EXISTS (SELECT 1 FROM presences p WHERE p.seance_id = s.id)
             ORDER BY s.heure_debut ASC'
        );
        $q3->execute([$enseignantId, $today]);
        $nonMarquees = $q3->fetchAll();

        $q4 = $pdo->prepare(
            'SELECT s.id, s.date, s.heure_debut, s.heure_fin, g.nom AS groupe_nom, m.nom AS matiere_nom
             FROM seances s
             LEFT JOIN groupes g ON g.id = s.groupe_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE s.enseignant_id = ? AND (s.date > CURDATE() OR (s.date = CURDATE() AND s.heure_debut >= CURTIME()))
             ORDER BY s.date ASC, s.heure_debut ASC
             LIMIT 1'
        );
        $q4->execute([$enseignantId]);
        $prochaine = $q4->fetch() ?: null;

        Response::success([
            'mes_seances_aujourd_hui' => $seancesToday,
            'mes_etudiants_count' => $etudiantsCount,
            'presences_non_marquees' => $nonMarquees,
            'prochaine_seance' => $prochaine,
        ]);
    }
}
