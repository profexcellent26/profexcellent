<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class MatiereController
{
    public function index(Request $request): void
    {
        $niveauGroup = strtolower(trim((string) ($request->query['niveau_group'] ?? '')));
        $pdo = Database::pdo();

        if ($niveauGroup !== '') {
            $st = $pdo->prepare(
                'SELECT id, nom, categorie, niveau_group
                 FROM matieres
                 WHERE niveau_group = ?
                 ORDER BY nom ASC'
            );
            $st->execute([$niveauGroup]);
            $items = $st->fetchAll();
        } else {
            $items = $pdo->query(
                'SELECT id, nom, categorie, niveau_group
                 FROM matieres
                 ORDER BY niveau_group ASC, nom ASC'
            )->fetchAll();
        }

        Response::success(['matieres' => $items]);
    }

    public function show(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT id, nom, categorie, niveau_group FROM matieres WHERE id = ? LIMIT 1');
        $st->execute([$id]);
        $item = $st->fetch();
        if (!$item) {
            Response::error('Matière introuvable', 404);
        }

        Response::success(['matiere' => $item]);
    }

    public function store(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'categorie' => 'required|in:litteraire,sciences,economie,technique,electronique,autre',
            'niveau_group' => 'required|in:primaire,college,lycee,universite',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $ins = $pdo->prepare(
            'INSERT INTO matieres (nom, categorie, niveau_group)
             VALUES (?, ?, ?)'
        );
        $ins->execute([
            trim((string) $body['nom']),
            strtolower(trim((string) $body['categorie'])),
            strtolower(trim((string) $body['niveau_group'])),
        ]);

        $id = (int) $pdo->lastInsertId();
        Response::success(['id' => $id], 201);
    }

    public function update(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }

        $body = $request->json();
        $errors = Validator::validate($body, [
            'nom' => 'required|min:2',
            'categorie' => 'required|in:litteraire,sciences,economie,technique,electronique,autre',
            'niveau_group' => 'required|in:primaire,college,lycee,universite',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE matieres
             SET nom = ?, categorie = ?, niveau_group = ?
             WHERE id = ?'
        );
        $st->execute([
            trim((string) $body['nom']),
            strtolower(trim((string) $body['categorie'])),
            strtolower(trim((string) $body['niveau_group'])),
            $id,
        ]);

        if ($st->rowCount() === 0) {
            Response::error('Matière introuvable', 404);
        }

        Response::success(['updated' => true]);
    }

    public function destroy(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id <= 0) {
            Response::error('ID invalide', 422);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare('DELETE FROM matieres WHERE id = ?');
        $st->execute([$id]);

        if ($st->rowCount() === 0) {
            Response::error('Matière introuvable', 404);
        }

        Response::success(['deleted' => true]);
    }
}
