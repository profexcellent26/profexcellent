<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\TenantContext;

final class SchoolController
{
    public function info(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);

        $pdo = Database::pdo();
        $row = $this->fetchSchoolRow($pdo, $schoolId);
        if ($row === null) {
            Response::error('School not found', 404);
        }

        Response::success([
            'name' => (string) ($row['name'] ?? ''),
            'logo' => $row['logo_url'] !== null && $row['logo_url'] !== '' ? (string) $row['logo_url'] : null,
            'address' => isset($row['address']) ? (string) $row['address'] : null,
            'phone' => isset($row['phone']) ? (string) $row['phone'] : null,
            'email' => isset($row['contact_email']) ? (string) $row['contact_email'] : null,
            'website' => isset($row['website']) ? (string) $row['website'] : null,
        ]);
    }

    public function update(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);

        $body = $request->json();
        $errors = Validator::validate($body, [
            'name' => 'required|min:2',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $hasExtended = $this->schoolsHasProfileColumns($pdo);

        if ($hasExtended) {
            $st = $pdo->prepare(
                'UPDATE schools SET
                    name = ?,
                    logo_url = ?,
                    address = ?,
                    phone = ?,
                    contact_email = ?,
                    website = ?
                 WHERE id = ?'
            );
            $st->execute([
                trim((string) $body['name']),
                isset($body['logo']) ? trim((string) $body['logo']) : null,
                isset($body['address']) ? trim((string) $body['address']) : null,
                isset($body['phone']) ? trim((string) $body['phone']) : null,
                isset($body['email']) ? trim((string) $body['email']) : null,
                isset($body['website']) ? trim((string) $body['website']) : null,
                $schoolId,
            ]);
        } else {
            $st = $pdo->prepare(
                'UPDATE schools SET name = ?, logo_url = ? WHERE id = ?'
            );
            $st->execute([
                trim((string) $body['name']),
                isset($body['logo']) ? trim((string) $body['logo']) : null,
                $schoolId,
            ]);
        }

        if ($st->rowCount() === 0) {
            $chk = $pdo->prepare('SELECT id FROM schools WHERE id = ?');
            $chk->execute([$schoolId]);
            if (!$chk->fetch()) {
                Response::error('School not found', 404);
            }
        }

        $row = $this->fetchSchoolRow($pdo, $schoolId);
        Response::success([
            'name' => (string) ($row['name'] ?? ''),
            'logo' => $row['logo_url'] !== null && $row['logo_url'] !== '' ? (string) $row['logo_url'] : null,
            'address' => isset($row['address']) ? (string) $row['address'] : null,
            'phone' => isset($row['phone']) ? (string) $row['phone'] : null,
            'email' => isset($row['contact_email']) ? (string) $row['contact_email'] : null,
            'website' => isset($row['website']) ? (string) $row['website'] : null,
        ]);
    }

    /**
     * @return array<string, mixed>|null
     */
    private function fetchSchoolRow(\PDO $pdo, int $schoolId): ?array
    {
        if ($this->schoolsHasProfileColumns($pdo)) {
            $st = $pdo->prepare(
                'SELECT id, name, logo_url, domain, address, phone, contact_email, website
                 FROM schools WHERE id = ? LIMIT 1'
            );
        } else {
            $st = $pdo->prepare(
                'SELECT id, name, logo_url, domain FROM schools WHERE id = ? LIMIT 1'
            );
        }
        $st->execute([$schoolId]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    private function schoolsHasProfileColumns(\PDO $pdo): bool
    {
        static $cache = null;
        if ($cache !== null) {
            return $cache;
        }
        try {
            $st = $pdo->query(
                "SHOW COLUMNS FROM schools LIKE 'address'"
            );
            $cache = $st !== false && $st->fetch() !== false;
        } catch (\Throwable) {
            $cache = false;
        }

        return $cache;
    }
}
