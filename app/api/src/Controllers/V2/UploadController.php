<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class UploadController
{
    public function profilePhoto(Request $request): void
    {
        $tmp = $_FILES['file']['tmp_name'] ?? null;
        if ($tmp === null || !is_uploaded_file($tmp)) {
            Response::error('file requis (multipart/form-data)', 422, [
                'file' => ['file est requis'],
            ]);
        }

        $maxBytes = 5 * 1024 * 1024;
        $size = (int) ($_FILES['file']['size'] ?? 0);
        if ($size > $maxBytes) {
            Response::error('Fichier trop volumineux (max 5 Mo)', 422);
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmp);
        $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
        if (!in_array($mime, $allowed, true)) {
            Response::error('Type d’image non autorisé', 422);
        }

        $extMap = [
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/gif' => 'gif',
        ];
        $ext = $extMap[$mime];

        $apiRoot = dirname(__DIR__, 3);
        $storageRoot = $apiRoot . '/storage/uploads/profiles';
        if (!is_dir($storageRoot) && !mkdir($storageRoot, 0755, true) && !is_dir($storageRoot)) {
            Response::error('Impossible de créer le dossier de stockage', 500);
        }

        $storedName = bin2hex(random_bytes(16)) . '.' . $ext;
        $fullPath = $storageRoot . '/' . $storedName;
        if (!move_uploaded_file($tmp, $fullPath)) {
            Response::error('Enregistrement du fichier impossible', 500);
        }

        $publicBase = rtrim(
            (string) ($_ENV['STORAGE_PUBLIC_URL'] ?? $_ENV['PUBLIC_UPLOAD_URL_BASE'] ?? $_ENV['APP_URL'] ?? ''),
            '/'
        );
        if ($publicBase === '') {
            $publicBase = 'http://localhost';
        }
        $relative = '/uploads/profiles/' . $storedName;
        $photoUrl = $publicBase . $relative;

        Response::success(['photo_url' => $photoUrl]);
    }

    /**
     * Category / asset image for formation categories (PNG, JPG, WebP, SVG).
     */
    public function categoryIcon(Request $request): void
    {
        $tmp = $_FILES['file']['tmp_name'] ?? null;
        if ($tmp === null || !is_uploaded_file($tmp)) {
            Response::error('file requis (multipart/form-data)', 422, [
                'file' => ['file est requis'],
            ]);
        }

        $maxBytes = 3 * 1024 * 1024;
        $size = (int) ($_FILES['file']['size'] ?? 0);
        if ($size > $maxBytes) {
            Response::error('Fichier trop volumineux (max 3 Mo)', 422);
        }

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmp);
        $allowed = [
            'image/jpeg',
            'image/png',
            'image/webp',
            'image/svg+xml',
        ];
        if (!in_array($mime, $allowed, true)) {
            Response::error('Type de fichier non autorisé (PNG, JPG, WebP, SVG)', 422);
        }

        $extMap = [
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/svg+xml' => 'svg',
        ];
        $ext = $extMap[$mime];

        $apiRoot = dirname(__DIR__, 3);
        $storageRoot = $apiRoot . '/storage/uploads/category-icons';
        if (!is_dir($storageRoot) && !mkdir($storageRoot, 0755, true) && !is_dir($storageRoot)) {
            Response::error('Impossible de créer le dossier de stockage', 500);
        }

        $storedName = bin2hex(random_bytes(16)) . '.' . $ext;
        $fullPath = $storageRoot . '/' . $storedName;
        if (!move_uploaded_file($tmp, $fullPath)) {
            Response::error('Enregistrement du fichier impossible', 500);
        }

        $publicBase = rtrim(
            (string) ($_ENV['STORAGE_PUBLIC_URL'] ?? $_ENV['PUBLIC_UPLOAD_URL_BASE'] ?? $_ENV['APP_URL'] ?? ''),
            '/'
        );
        if ($publicBase === '') {
            $publicBase = 'http://localhost';
        }
        $relative = '/uploads/category-icons/' . $storedName;
        $iconUrl = $publicBase . $relative;

        Response::success(['icon_url' => $iconUrl]);
    }
}
