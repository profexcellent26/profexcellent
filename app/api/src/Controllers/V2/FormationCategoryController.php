<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class FormationCategoryController
{
    private function ensureTable(PDO $pdo): void
    {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS formation_categories (
                id INT AUTO_INCREMENT PRIMARY KEY,
                titre_fr VARCHAR(255) NOT NULL DEFAULT "",
                titre_en VARCHAR(255) NOT NULL DEFAULT "",
                titre_ar VARCHAR(255) NOT NULL DEFAULT "",
                couleur VARCHAR(32) NOT NULL DEFAULT "#4F46E5",
                icon_url VARCHAR(512) DEFAULT NULL,
                featured TINYINT(1) NOT NULL DEFAULT 0,
                sort_order INT NOT NULL DEFAULT 0,
                actif TINYINT(1) NOT NULL DEFAULT 1,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4'
        );
    }

    public function index(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $st = $pdo->query(
            'SELECT * FROM formation_categories ORDER BY sort_order ASC, id ASC'
        );
        $rows = $st->fetchAll();
        foreach ($rows as &$r) {
            $r['public_code'] = sprintf('PE-CAT-%06d', (int) $r['id']);
        }
        unset($r);
        Response::success(['categories' => $rows]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $st = $pdo->prepare('SELECT * FROM formation_categories WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Catégorie introuvable', 404);
        }
        $row['public_code'] = sprintf('PE-CAT-%06d', $id);
        Response::success(['category' => $row]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'titre_fr' => 'required|min:2',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $max = (int) $pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM formation_categories')->fetchColumn();
        $st = $pdo->prepare(
            'INSERT INTO formation_categories
            (titre_fr, titre_en, titre_ar, couleur, icon_url, featured, sort_order, actif, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $st->execute([
            (string) $body['titre_fr'],
            (string) ($body['titre_en'] ?? ''),
            (string) ($body['titre_ar'] ?? ''),
            (string) ($body['couleur'] ?? '#4F46E5'),
            isset($body['icon_url']) ? (string) $body['icon_url'] : null,
            !empty($body['featured']) ? 1 : 0,
            $max + 1,
            isset($body['actif']) ? ((int) $body['actif'] ? 1 : 0) : 1,
        ]);
        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'titre_fr' => 'required|min:2',
        ]);
        Validator::failIfAny($errors);
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $st = $pdo->prepare(
            'UPDATE formation_categories SET
             titre_fr=?, titre_en=?, titre_ar=?, couleur=?, icon_url=?, featured=?, actif=?
             WHERE id=?'
        );
        $st->execute([
            (string) $body['titre_fr'],
            (string) ($body['titre_en'] ?? ''),
            (string) ($body['titre_ar'] ?? ''),
            (string) ($body['couleur'] ?? '#4F46E5'),
            isset($body['icon_url']) ? (string) $body['icon_url'] : null,
            !empty($body['featured']) ? 1 : 0,
            isset($body['actif']) ? ((int) $body['actif'] ? 1 : 0) : 1,
            $id,
        ]);
        if ($st->rowCount() === 0) {
            Response::error('Catégorie introuvable', 404);
        }
        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $st = $pdo->prepare('DELETE FROM formation_categories WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Catégorie introuvable', 404);
        }
        Response::success(['deleted' => true]);
    }

    public function moveUp(Request $request): void
    {
        $this->swapOrder((int) ($request->routeParams['id'] ?? 0), -1);
    }

    public function moveDown(Request $request): void
    {
        $this->swapOrder((int) ($request->routeParams['id'] ?? 0), 1);
    }

    private function swapOrder(int $id, int $dir): void
    {
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }
        $pdo = Database::pdo();
        $this->ensureTable($pdo);
        $st = $pdo->prepare('SELECT id, sort_order FROM formation_categories WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $cur = $st->fetch();
        if (!$cur) {
            Response::error('Catégorie introuvable', 404);
        }
        $order = (int) $cur['sort_order'];
        if ($dir < 0) {
            $nb = $pdo->prepare(
                'SELECT id, sort_order FROM formation_categories WHERE sort_order < ? ORDER BY sort_order DESC LIMIT 1'
            );
            $nb->execute([$order]);
        } else {
            $nb = $pdo->prepare(
                'SELECT id, sort_order FROM formation_categories WHERE sort_order > ? ORDER BY sort_order ASC LIMIT 1'
            );
            $nb->execute([$order]);
        }
        $neighbor = $nb->fetch();
        if (!$neighbor) {
            Response::success(['moved' => false]);
        }
        $nid = (int) $neighbor['id'];
        $norder = (int) $neighbor['sort_order'];
        $u1 = $pdo->prepare('UPDATE formation_categories SET sort_order = ? WHERE id = ?');
        $u1->execute([$norder, $id]);
        $u1->execute([$order, $nid]);
        Response::success(['moved' => true]);
    }
}
