<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class CentreController
{
    private static bool $schemaEnsured = false;

    private function ensureSchema(\PDO $pdo): void
    {
        if (self::$schemaEnsured) {
            return;
        }
        self::$schemaEnsured = true;
        try {
            $pdo->exec('ALTER TABLE centre_parametres ADD COLUMN langues_supportees_json TEXT NULL');
        } catch (\Throwable) {
        }
    }

    public function get(Request $request): void
    {
        $pdo = Database::pdo();
        $st = $pdo->query('SELECT * FROM centre ORDER BY id DESC LIMIT 1');
        $centre = $st->fetch() ?: null;
        Response::success(['centre' => $centre]);
    }

    public function update(Request $request): void
    {
        $body = $request->json();
        $pdo = Database::pdo();
        $exists = $pdo->query('SELECT id FROM centre ORDER BY id DESC LIMIT 1')->fetchColumn();
        if ($exists) {
            $st = $pdo->prepare(
                'UPDATE centre SET nom=?, logo=?, adresse=?, tel=?, email=?, website=?, slogan=?, couleur_primaire=?, updated_at=NOW() WHERE id=?'
            );
            $st->execute([
                (string) ($body['nom'] ?? ''),
                (string) ($body['logo_url'] ?? ''),
                (string) ($body['adresse'] ?? ''),
                (string) ($body['telephone'] ?? ''),
                (string) ($body['email'] ?? ''),
                (string) ($body['website'] ?? ''),
                (string) ($body['slogan'] ?? ''),
                (string) ($body['couleur_primaire'] ?? '#4F46E5'),
                (int) $exists,
            ]);
        } else {
            $st = $pdo->prepare(
                'INSERT INTO centre (nom, logo, adresse, tel, email, website, slogan, couleur_primaire, created_at, updated_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW(), NOW())'
            );
            $st->execute([
                (string) ($body['nom'] ?? ''),
                (string) ($body['logo_url'] ?? ''),
                (string) ($body['adresse'] ?? ''),
                (string) ($body['telephone'] ?? ''),
                (string) ($body['email'] ?? ''),
                (string) ($body['website'] ?? ''),
                (string) ($body['slogan'] ?? ''),
                (string) ($body['couleur_primaire'] ?? '#4F46E5'),
            ]);
        }
        Response::success(['updated' => true]);
    }

    public function logo(Request $request): void
    {
        $body = $request->json();
        $url = (string) ($body['logo_url'] ?? '');
        if ($url === '') {
            Response::error('logo_url requis', 422);
        }
        $pdo = Database::pdo();
        $id = (int) ($pdo->query('SELECT id FROM centre ORDER BY id DESC LIMIT 1')->fetchColumn() ?: 0);
        if ($id <= 0) {
            Response::error('Centre introuvable', 404);
        }
        $pdo->prepare('UPDATE centre SET logo = ?, updated_at=NOW() WHERE id = ?')->execute([$url, $id]);
        Response::success(['updated' => true, 'logo_url' => $url]);
    }

    public function parametres(Request $request): void
    {
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $st = $pdo->query('SELECT * FROM centre_parametres ORDER BY id DESC LIMIT 1');
        $row = $st->fetch() ?: null;
        Response::success(['parametres' => $row]);
    }

    public function updateParametres(Request $request): void
    {
        $body = $request->json();
        $pdo = Database::pdo();
        $this->ensureSchema($pdo);
        $id = (int) ($pdo->query('SELECT id FROM centre_parametres ORDER BY id DESC LIMIT 1')->fetchColumn() ?: 0);
        if ($id <= 0) {
            Response::error('Paramètres centre introuvables', 404);
        }
        $supported = $body['langues_supportees_json'] ?? null;
        if (is_array($supported)) {
            $supported = json_encode($supported, JSON_UNESCAPED_UNICODE);
        } elseif (!is_string($supported) || trim($supported) === '') {
            $supported = null;
        }
        $st = $pdo->prepare(
            'UPDATE centre_parametres SET
                frais_inscription_defaut = ?,
                montant_mensuel_defaut = ?,
                jour_limite_paiement = ?,
                envoi_rappels_auto = ?,
                langue_defaut = ?,
                annee_scolaire_courante = ?,
                langues_supportees_json = ?
             WHERE id = ?'
        );
        $st->execute([
            (float) ($body['frais_inscription_defaut'] ?? 0),
            (float) ($body['montant_mensuel_defaut'] ?? 0),
            (int) ($body['jour_limite_paiement'] ?? 5),
            !empty($body['envoi_rappels_auto']) ? 1 : 0,
            (string) ($body['langue_defaut'] ?? 'fr'),
            (string) ($body['annee_scolaire_courante'] ?? ''),
            $supported,
            $id,
        ]);
        Response::success(['updated' => true]);
    }
}
