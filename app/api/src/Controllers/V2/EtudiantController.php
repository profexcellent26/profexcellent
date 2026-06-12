<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class EtudiantController
{
    public function index(Request $request): void
    {
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = max(1, min(100, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($request->query['search'] ?? ''));
        $groupeId = (int) ($request->query['groupe_id'] ?? 0);
        $niveauId = (int) ($request->query['niveau_scolaire_id'] ?? 0);
        $status = trim((string) ($request->query['status'] ?? ''));

        $pdo = Database::pdo();
        $where = ['1=1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(CONCAT(u.nom, " ", u.prenom) LIKE ? OR e.numero_etudiant LIKE ? OR e.telephone LIKE ?)';
            $params[] = '%' . $search . '%';
            $params[] = '%' . $search . '%';
            $params[] = '%' . $search . '%';
        }
        if ($groupeId > 0) {
            $where[] = 'e.groupe_id = ?';
            $params[] = $groupeId;
        }
        if ($niveauId > 0) {
            $ns = $pdo->prepare('SELECT nom_fr FROM niveaux_scolaires WHERE id = ? LIMIT 1');
            $ns->execute([$niveauId]);
            $niveauName = $ns->fetchColumn();
            if ($niveauName !== false) {
                $where[] = 'e.niveau_scolaire = ?';
                $params[] = (string) $niveauName;
            }
        }
        if (in_array($status, ['actif', 'parti'], true)) {
            $where[] = 'e.status = ?';
            $params[] = $status;
        }

        $whereSql = implode(' AND ', $where);
        $countSt = $pdo->prepare("SELECT COUNT(*) FROM etudiants e INNER JOIN users u ON u.id = e.user_id WHERE {$whereSql}");
        $countSt->execute($params);
        $total = (int) $countSt->fetchColumn();

        $listSql = "SELECT
                e.id, e.numero_etudiant, e.niveau_scolaire, e.telephone, e.status, e.date_inscription,
                e.groupe_id, g.nom AS groupe_nom,
                u.nom, u.prenom, u.email,
                (
                    SELECT p2.statut FROM paiements p2
                    WHERE p2.etudiant_id = e.id
                    ORDER BY p2.annee DESC, p2.mois DESC, p2.id DESC
                    LIMIT 1
                ) AS paiement_statut
            FROM etudiants e
            INNER JOIN users u ON u.id = e.user_id
            LEFT JOIN groupes g ON g.id = e.groupe_id
            WHERE {$whereSql}
            ORDER BY e.id DESC
            LIMIT {$perPage} OFFSET {$offset}";
        $st = $pdo->prepare($listSql);
        $st->execute($params);
        $items = $st->fetchAll();

        $lastPage = max(1, (int) ceil($total / $perPage));
        Response::successList($items, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
            'per_page' => $perPage,
        ]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT
                e.*,
                u.nom, u.prenom, u.email, u.telephone AS user_telephone, u.photo,
                g.nom AS groupe_nom
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             LEFT JOIN groupes g ON g.id = e.groupe_id
             WHERE e.id = ?
             LIMIT 1'
        );
        $st->execute([$id]);
        $etudiant = $st->fetch();
        if (!$etudiant) {
            Response::error('Étudiant introuvable', 404);
        }

        $m = $pdo->prepare(
            'SELECT m.id, m.nom, m.categorie, m.niveau_group
             FROM etudiant_matieres em
             INNER JOIN matieres m ON m.id = em.matiere_id
             WHERE em.etudiant_id = ?
             ORDER BY m.nom ASC'
        );
        $m->execute([$id]);

        Response::success([
            'etudiant' => $etudiant,
            'matieres' => $m->fetchAll(),
        ]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom_prenom' => 'required|min:2',
            'nom_prenom_parent' => 'required|min:2',
            'telephone' => 'required|min:8',
            'niveau_scolaire_id' => 'required|int',
            'date_inscription' => 'required|min:8',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe,live',
        ]);
        Validator::failIfAny($errors);

        $matiereIds = $this->sanitizeIds($body['matiere_ids'] ?? []);
        $groupeId = isset($body['groupe_id']) && $body['groupe_id'] !== null ? (int) $body['groupe_id'] : null;
        $packId = isset($body['pack_id']) && $body['pack_id'] !== null ? (int) $body['pack_id'] : null;
        $fraisInscription = isset($body['frais_inscription']) ? (float) $body['frais_inscription'] : 0.0;
        $montantMensuel = isset($body['montant_mensuel']) ? (float) $body['montant_mensuel'] : 0.0;
        $typeCours = trim((string) ($body['type_cours'] ?? 'presentiel'));
        $allowedTypes = ['presentiel', 'distance', 'domicile', 'individuel', 'groupe', 'live'];
        if (!in_array($typeCours, $allowedTypes, true)) {
            $typeCours = 'presentiel';
        }

        $pdo = Database::pdo();
        $pdo->beginTransaction();
        try {
            $niveauId = (int) $body['niveau_scolaire_id'];
            $ns = $pdo->prepare('SELECT nom_fr, groupe FROM niveaux_scolaires WHERE id = ? LIMIT 1');
            $ns->execute([$niveauId]);
            $niveau = $ns->fetch();
            if (!$niveau) {
                Response::error('Niveau scolaire introuvable', 404);
            }

            [$nom, $prenom] = $this->splitFullName((string) $body['nom_prenom']);
            $email = $this->generateStudentEmail($nom, $prenom, $pdo);
            $password = password_hash(bin2hex(random_bytes(8)), PASSWORD_BCRYPT);
            $u = $pdo->prepare(
                'INSERT INTO users (nom, prenom, email, password, role, telephone, status, created_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, NOW())'
            );
            $u->execute([$nom, $prenom, $email, $password, 'etudiant', (string) $body['telephone'], 'active']);
            $userId = (int) $pdo->lastInsertId();

            $numero = $this->generateStudentNumber($pdo, (string) $body['date_inscription']);
            $e = $pdo->prepare(
                'INSERT INTO etudiants
                 (user_id, numero_etudiant, nom_parent, telephone, niveau_scolaire, date_inscription, frais_inscription, montant_mensuel, type_cours, groupe_id, pack_id, status, created_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
            );
            $e->execute([
                $userId,
                $numero,
                trim((string) $body['nom_prenom_parent']),
                trim((string) $body['telephone']),
                (string) $niveau['nom_fr'],
                (string) $body['date_inscription'],
                $fraisInscription,
                $montantMensuel,
                $typeCours,
                $groupeId,
                $packId,
                'actif',
            ]);
            $etudiantId = (int) $pdo->lastInsertId();

            if ($matiereIds !== []) {
                $insM = $pdo->prepare('INSERT IGNORE INTO etudiant_matieres (etudiant_id, matiere_id) VALUES (?, ?)');
                foreach ($matiereIds as $mid) {
                    $insM->execute([$etudiantId, $mid]);
                }
            }
            $pdo->commit();
            Response::success([
                'id' => $etudiantId,
                'numero_etudiant' => $numero,
                'user_id' => $userId,
                'email' => $email,
            ], 201);
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de créer l’étudiant', 500);
        }
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom_prenom' => 'required|min:2',
            'nom_prenom_parent' => 'required|min:2',
            'telephone' => 'required|min:8',
            'niveau_scolaire_id' => 'required|int',
            'date_inscription' => 'required|min:8',
            'type_cours' => 'required|in:presentiel,distance,domicile,individuel,groupe,live',
        ]);
        Validator::failIfAny($errors);

        $matiereIds = $this->sanitizeIds($body['matiere_ids'] ?? []);
        $groupeId = isset($body['groupe_id']) && $body['groupe_id'] !== null ? (int) $body['groupe_id'] : null;
        $packId = isset($body['pack_id']) && $body['pack_id'] !== null ? (int) $body['pack_id'] : null;
        $fraisInscription = isset($body['frais_inscription']) ? (float) $body['frais_inscription'] : 0.0;
        $montantMensuel = isset($body['montant_mensuel']) ? (float) $body['montant_mensuel'] : 0.0;
        $typeCours = trim((string) ($body['type_cours'] ?? 'presentiel'));
        $allowedTypes = ['presentiel', 'distance', 'domicile', 'individuel', 'groupe', 'live'];
        if (!in_array($typeCours, $allowedTypes, true)) {
            $typeCours = 'presentiel';
        }

        $pdo = Database::pdo();
        $pdo->beginTransaction();
        try {
            $current = $pdo->prepare('SELECT user_id FROM etudiants WHERE id = ? LIMIT 1');
            $current->execute([$id]);
            $row = $current->fetch();
            if (!$row) {
                Response::error('Étudiant introuvable', 404);
            }
            $userId = (int) $row['user_id'];

            $niveauId = (int) $body['niveau_scolaire_id'];
            $ns = $pdo->prepare('SELECT nom_fr FROM niveaux_scolaires WHERE id = ? LIMIT 1');
            $ns->execute([$niveauId]);
            $niveauName = $ns->fetchColumn();
            if ($niveauName === false) {
                Response::error('Niveau scolaire introuvable', 404);
            }

            [$nom, $prenom] = $this->splitFullName((string) $body['nom_prenom']);
            $u = $pdo->prepare(
                'UPDATE users SET nom = ?, prenom = ?, telephone = ? WHERE id = ?'
            );
            $u->execute([$nom, $prenom, trim((string) $body['telephone']), $userId]);

            $et = $pdo->prepare(
                'UPDATE etudiants SET nom_parent = ?, telephone = ?, niveau_scolaire = ?, date_inscription = ?, frais_inscription = ?, montant_mensuel = ?, type_cours = ?, groupe_id = ?, pack_id = ?
                 WHERE id = ?'
            );
            $et->execute([
                trim((string) $body['nom_prenom_parent']),
                trim((string) $body['telephone']),
                (string) $niveauName,
                (string) $body['date_inscription'],
                $fraisInscription,
                $montantMensuel,
                $typeCours,
                $groupeId,
                $packId,
                $id,
            ]);

            $pdo->prepare('DELETE FROM etudiant_matieres WHERE etudiant_id = ?')->execute([$id]);
            if ($matiereIds !== []) {
                $insM = $pdo->prepare('INSERT IGNORE INTO etudiant_matieres (etudiant_id, matiere_id) VALUES (?, ?)');
                foreach ($matiereIds as $mid) {
                    $insM->execute([$id, $mid]);
                }
            }
            $pdo->commit();
            Response::success(['updated' => true]);
        } catch (\Throwable) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            Response::error('Impossible de mettre à jour l’étudiant', 500);
        }
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }
        $body = $request->json();
        $motif = trim((string) ($body['motif_depart'] ?? 'Suppression admin'));

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE etudiants SET status = ?, date_depart = CURDATE(), motif_depart = ? WHERE id = ?'
        );
        $st->execute(['parti', $motif, $id]);
        if ($st->rowCount() === 0) {
            Response::error('Étudiant introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function paiements(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT * FROM paiements WHERE etudiant_id = ? ORDER BY annee DESC, mois DESC, id DESC'
        );
        $st->execute([$id]);
        Response::success(['paiements' => $st->fetchAll()]);
    }

    public function presences(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT p.id, p.statut, p.marked_at, s.date, s.heure_debut, s.heure_fin, m.nom AS matiere
             FROM presences p
             INNER JOIN seances s ON s.id = p.seance_id
             LEFT JOIN matieres m ON m.id = s.matiere_id
             WHERE p.etudiant_id = ?
             ORDER BY s.date DESC, s.heure_debut DESC'
        );
        $st->execute([$id]);
        Response::success(['presences' => $st->fetchAll()]);
    }

    public function rapport(Request $request): void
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

    public function partis(Request $request): void
    {
        $search = trim((string) ($request->query['search'] ?? ''));
        $pdo = Database::pdo();
        $params = ['parti'];
        $where = 'e.status = ?';
        if ($search !== '') {
            $where .= ' AND CONCAT(u.nom, " ", u.prenom) LIKE ?';
            $params[] = '%' . $search . '%';
        }
        $st = $pdo->prepare(
            "SELECT
                e.id, e.numero_etudiant, e.niveau_scolaire, e.date_depart, e.motif_depart, e.solde_final,
                CONCAT(u.nom, ' ', u.prenom) AS nom
             FROM etudiants e
             INNER JOIN users u ON u.id = e.user_id
             WHERE {$where}
             ORDER BY e.date_depart DESC, e.id DESC"
        );
        $st->execute($params);
        Response::success(['items' => $st->fetchAll()]);
    }

    public function marquerParti(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $motif = (string) ($body['motif_depart'] ?? 'autre');
        $dateDepart = (string) ($body['date_depart'] ?? date('Y-m-d'));
        $solde = (float) ($body['solde_final'] ?? 0);
        if (!in_array($motif, ['fin_scolarite', 'demenagement', 'insatisfaction', 'financier', 'autre'], true)) {
            $motif = 'autre';
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE etudiants
             SET status = "parti", motif_depart = ?, date_depart = ?, solde_final = ?
             WHERE id = ?'
        );
        $st->execute([$motif, $dateDepart, $solde, $id]);
        if ($st->rowCount() === 0) {
            Response::error('Étudiant introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function reactiver(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE etudiants
             SET status = "actif", motif_depart = NULL, date_depart = NULL
             WHERE id = ?'
        );
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Étudiant introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    /**
     * @param mixed $value
     * @return list<int>
     */
    private function sanitizeIds(mixed $value): array
    {
        if (!is_array($value)) {
            return [];
        }
        $ids = [];
        foreach ($value as $v) {
            $id = (int) $v;
            if ($id > 0) {
                $ids[] = $id;
            }
        }
        return array_values(array_unique($ids));
    }

    /**
     * @return array{0:string,1:string}
     */
    private function splitFullName(string $full): array
    {
        $parts = preg_split('/\s+/', trim($full)) ?: [];
        $nom = trim((string) array_shift($parts));
        $prenom = trim(implode(' ', $parts));
        if ($prenom === '') {
            $prenom = $nom;
        }
        return [$nom, $prenom];
    }

    private function generateStudentEmail(string $nom, string $prenom, \PDO $pdo): string
    {
        $base = strtolower(preg_replace('/[^a-z0-9]+/i', '.', $nom . '.' . $prenom) ?? 'etudiant');
        $base = trim($base, '.');
        if ($base === '') {
            $base = 'etudiant';
        }
        $i = 1;
        do {
            $candidate = $base . $i . '@profexcellent.local';
            $st = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
            $st->execute([$candidate]);
            $exists = $st->fetch();
            $i++;
        } while ($exists);
        return $candidate;
    }

    private function generateStudentNumber(\PDO $pdo, string $dateInscription): string
    {
        $year = (int) date('Y', strtotime($dateInscription));
        if ($year < 2000 || $year > 2100) {
            $year = (int) date('Y');
        }
        $prefix = 'PE-' . $year . '-';
        $st = $pdo->prepare('SELECT numero_etudiant FROM etudiants WHERE numero_etudiant LIKE ? ORDER BY id DESC LIMIT 1');
        $st->execute([$prefix . '%']);
        $last = (string) ($st->fetchColumn() ?: '');
        $next = 1;
        if ($last !== '') {
            $parts = explode('-', $last);
            $seq = (int) end($parts);
            $next = $seq + 1;
        }
        return sprintf('%s%03d', $prefix, $next);
    }
}
