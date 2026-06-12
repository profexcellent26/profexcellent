<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use PDO;
use PDOException;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\TenantContext;

final class NiveauController
{
    public function index(Request $request): void
    {
        $group = strtolower(trim((string) ($request->query['groupe'] ?? '')));
        $pdo = Database::pdo();

        if ($group !== '') {
            $st = $pdo->prepare(
                'SELECT id, nom_fr, nom_ar, groupe, ordre, subsection
                 FROM niveaux_scolaires
                 WHERE groupe = ?
                 ORDER BY ordre ASC, id ASC'
            );
            $st->execute([$group]);
        } else {
            $st = $pdo->query(
                'SELECT id, nom_fr, nom_ar, groupe, ordre, subsection
                 FROM niveaux_scolaires
                 ORDER BY FIELD(groupe, "primaire", "college", "lycee", "universite"), ordre ASC, id ASC'
            );
        }

        $rows = $st->fetchAll();
        Response::success(['niveaux' => $rows]);
    }

    /** Admin: insert niveaux + matières de référence (idempotent). */
    public function seedMorocco(Request $request): void
    {
        TenantContext::assertRole($request, ['admin']);
        $path = dirname(__DIR__, 3) . '/docs/sql/24_referentiel_seed_only.sql';
        if (!is_readable($path)) {
            Response::error('Fichier SQL de référence introuvable', 500);
        }
        $sql = file_get_contents($path);
        if ($sql === false || trim($sql) === '') {
            Response::error('Fichier SQL vide', 500);
        }
        $pdo = Database::pdo();
        $multiOk = false;
        try {
            $pdo->setAttribute(PDO::MYSQL_ATTR_MULTI_STATEMENTS, true);
            $multiOk = true;
        } catch (\Throwable $e) {
        }
        try {
            $pdo->exec('SET NAMES utf8mb4');
            $pdo->exec($sql);
        } catch (PDOException $e) {
            Response::error('Échec du chargement du référentiel', 500);
        } finally {
            if ($multiOk) {
                try {
                    $pdo->setAttribute(PDO::MYSQL_ATTR_MULTI_STATEMENTS, false);
                } catch (\Throwable $e) {
                }
            }
        }
        Response::success(['ok' => true]);
    }

    public function store(Request $request): void
    {
        TenantContext::assertRole($request, ['admin']);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom_fr' => 'required|min:2',
            'groupe' => 'required|in:primaire,college,lycee,universite',
            'ordre' => 'required|int',
        ]);
        Validator::failIfAny($errors);

        $subVal = null;
        if (isset($body['subsection']) && $body['subsection'] !== null && $body['subsection'] !== '') {
            $s = (int) $body['subsection'];
            if ($s < 1 || $s > 3) {
                Response::error('Validation failed', 422, ['subsection' => ['subsection must be 1, 2 or 3']]);
            }
            $subVal = $s;
        }

        $pdo = Database::pdo();
        $nomAr = isset($body['nom_ar']) ? trim((string) $body['nom_ar']) : '';
        $ins = $pdo->prepare(
            'INSERT INTO niveaux_scolaires (nom_fr, nom_ar, groupe, ordre, subsection)
             VALUES (?, ?, ?, ?, ?)'
        );
        $ins->execute([
            trim((string) $body['nom_fr']),
            $nomAr !== '' ? $nomAr : null,
            strtolower(trim((string) $body['groupe'])),
            (int) $body['ordre'],
            $subVal,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        TenantContext::assertRole($request, ['admin']);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom_fr' => 'required|min:2',
            'groupe' => 'required|in:primaire,college,lycee,universite',
            'ordre' => 'required|int',
        ]);
        Validator::failIfAny($errors);

        $subVal = null;
        if (isset($body['subsection']) && $body['subsection'] !== null && $body['subsection'] !== '') {
            $s = (int) $body['subsection'];
            if ($s < 1 || $s > 3) {
                Response::error('Validation failed', 422, ['subsection' => ['subsection must be 1, 2 or 3']]);
            }
            $subVal = $s;
        }

        $pdo = Database::pdo();
        $nomAr = isset($body['nom_ar']) ? trim((string) $body['nom_ar']) : '';
        $st = $pdo->prepare(
            'UPDATE niveaux_scolaires
             SET nom_fr = ?, nom_ar = ?, groupe = ?, ordre = ?, subsection = ?
             WHERE id = ?'
        );
        $st->execute([
            trim((string) $body['nom_fr']),
            $nomAr !== '' ? $nomAr : null,
            strtolower(trim((string) $body['groupe'])),
            (int) $body['ordre'],
            $subVal,
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Niveau introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        TenantContext::assertRole($request, ['admin']);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }
        $pdo = Database::pdo();
        $checks = [
            'SELECT COUNT(*) FROM groupes WHERE niveau_id = ?',
            'SELECT COUNT(*) FROM enseignant_matieres WHERE niveau_id = ?',
            'SELECT COUNT(*) FROM live_courses WHERE niveau_id = ?',
            'SELECT COUNT(*) FROM formations WHERE niveau_id = ?',
        ];
        foreach ($checks as $q) {
            $c = $pdo->prepare($q);
            $c->execute([$id]);
            if ((int) $c->fetchColumn() > 0) {
                Response::error('Ce niveau est encore utilisé (groupes, cours, etc.)', 409);
            }
        }
        $del = $pdo->prepare('DELETE FROM niveaux_scolaires WHERE id = ?');
        $del->execute([$id]);
        if ($del->rowCount() === 0) {
            Response::error('Niveau introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }
}
