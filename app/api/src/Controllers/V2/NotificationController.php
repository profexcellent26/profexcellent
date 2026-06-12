<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class NotificationController
{
    public function index(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC');
        $st->execute([$userId]);
        Response::success(['notifications' => $st->fetchAll()]);
    }

    public function lu(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE notifications SET lu = 1 WHERE id = ? AND user_id = ?');
        $st->execute([$id, $userId]);
        Response::success(['updated' => true]);
    }

    public function lireTout(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $pdo->prepare('UPDATE notifications SET lu = 1 WHERE user_id = ?')->execute([$userId]);
        Response::success(['updated' => true]);
    }

    public function count(Request $request): void
    {
        $userId = (int) ($request->user->sub ?? 0);
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND lu = 0');
        $st->execute([$userId]);
        Response::success(['count' => (int) $st->fetchColumn()]);
    }

    public function envoyer(Request $request): void
    {
        $body = $request->json();
        $dest = $body['destinataires'] ?? 'all';
        $titre = (string) ($body['titre'] ?? '');
        $corps = (string) ($body['corps'] ?? '');
        $type = (string) ($body['type'] ?? 'annonce_generale');
        if ($titre === '' || $corps === '') {
            Response::error('titre et corps requis', 422);
        }

        $pdo = Database::pdo();
        $targets = $this->resolveTargets($pdo, $dest);
        if ($targets === []) {
            Response::success(['sent' => 0]);
        }
        $ins = $pdo->prepare('INSERT INTO notifications (user_id, titre, corps, type, lu, created_at) VALUES (?, ?, ?, ?, 0, NOW())');
        foreach ($targets as $uid) {
            $ins->execute([$uid, $titre, $corps, $type]);
        }
        $this->sendFcmBestEffort($targets, $titre, $corps, $type);
        Response::success(['sent' => count($targets)]);
    }

    /**
     * @param mixed $dest
     * @return list<int>
     */
    private function resolveTargets(\PDO $pdo, mixed $dest): array
    {
        if (is_array($dest)) {
            $ids = [];
            foreach ($dest as $v) {
                $id = (int) $v;
                if ($id > 0) {
                    $ids[] = $id;
                }
            }
            return array_values(array_unique($ids));
        }

        $destStr = strtolower((string) $dest);
        if ($destStr === 'profs') {
            $st = $pdo->query("SELECT id FROM users WHERE role = 'prof' AND status = 'active'");
        } elseif ($destStr === 'etudiants') {
            $st = $pdo->query("SELECT id FROM users WHERE role = 'etudiant' AND status = 'active'");
        } else {
            $st = $pdo->query("SELECT id FROM users WHERE status = 'active'");
        }
        $ids = [];
        foreach ($st->fetchAll() as $r) {
            $ids[] = (int) $r['id'];
        }
        return $ids;
    }

    /**
     * Best-effort FCM broadcast via legacy HTTP if env vars are set.
     *
     * @param list<int> $userIds
     */
    private function sendFcmBestEffort(array $userIds, string $title, string $body, string $type): void
    {
        $serverKey = $_ENV['FCM_SERVER_KEY'] ?? '';
        if ($serverKey === '' || $userIds === []) {
            return;
        }
        // app must maintain tokens store externally; if table absent, skip gracefully
        try {
            $pdo = Database::pdo();
            $in = implode(',', array_fill(0, count($userIds), '?'));
            $st = $pdo->prepare("SELECT token FROM user_fcm_tokens WHERE user_id IN ({$in})");
            $st->execute($userIds);
            $tokens = array_values(array_filter(array_map(static fn ($r) => (string) ($r['token'] ?? ''), $st->fetchAll())));
            if ($tokens === []) {
                return;
            }
            $payload = json_encode([
                'registration_ids' => $tokens,
                'notification' => ['title' => $title, 'body' => $body],
                'data' => ['type' => $type],
            ], JSON_UNESCAPED_UNICODE);
            $ch = curl_init('https://fcm.googleapis.com/fcm/send');
            curl_setopt_array($ch, [
                CURLOPT_POST => true,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_HTTPHEADER => [
                    'Authorization: key=' . $serverKey,
                    'Content-Type: application/json',
                ],
                CURLOPT_POSTFIELDS => $payload,
                CURLOPT_TIMEOUT => 10,
            ]);
            curl_exec($ch);
            curl_close($ch);
        } catch (\Throwable) {
            // no-op (best effort)
        }
    }
}
