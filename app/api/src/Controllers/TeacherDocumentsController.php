<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

/**
 * Document conversion for the Teacher Panel live workspace.
 *
 * Accepts a multipart upload (`file=`) — or a JSON `{file_base64, file_name}` — and
 * returns one of four shapes the Flutter workspace can render directly:
 *
 *   { "type": "pdf",    "data": { "base64": "..." } }
 *   { "type": "slides", "data": { "images": ["data:image/png;base64,..."] } }
 *   { "type": "html",   "data": { "html": "<p>...</p>" } }
 *   { "type": "table",  "data": { "rows": [["A1","B1"], ["A2","B2"]] } }
 *
 * PPTX / DOCX conversion uses LibreOffice (`soffice --headless --convert-to ...`)
 * when available; PhpSpreadsheet handles XLSX. PDFs are returned untouched so
 * Flutter can render them with `syncfusion_flutter_pdfviewer` directly.
 */
final class TeacherDocumentsController
{
    private const MAX_BYTES = 25 * 1024 * 1024;

    public function convert(Request $request): void
    {
        [$bytes, $name] = $this->readUpload($request);
        $ext = strtolower(pathinfo($name, PATHINFO_EXTENSION));
        if ($ext === '') {
            Response::error('Extension de fichier manquante', 422);
        }

        $tempDir = $this->ensureTempDir();
        $uuid = bin2hex(random_bytes(8));
        $path = $tempDir . '/' . $uuid . '.' . $ext;
        if (file_put_contents($path, $bytes) === false) {
            Response::error('Impossible d\'écrire le fichier temporaire', 500);
        }

        try {
            switch ($ext) {
                case 'pdf':
                    Response::success([
                        'type' => 'pdf',
                        'data' => ['base64' => base64_encode($bytes)],
                    ]);
                    // no break — Response::success exits.
                case 'pptx':
                case 'ppt':
                    $images = $this->convertPptxToImages($path, $tempDir, $uuid);
                    Response::success([
                        'type' => 'slides',
                        'data' => ['images' => $images],
                    ]);
                case 'docx':
                case 'doc':
                    $html = $this->convertDocxToHtml($path, $tempDir, $uuid);
                    Response::success([
                        'type' => 'html',
                        'data' => ['html' => $html],
                    ]);
                case 'xlsx':
                case 'xls':
                case 'csv':
                    $rows = $this->convertSpreadsheet($path);
                    Response::success([
                        'type' => 'table',
                        'data' => ['rows' => $rows],
                    ]);
                default:
                    Response::error('Format non supporté: .' . $ext, 415);
            }
        } finally {
            $this->cleanupArtifacts($tempDir, $uuid);
        }
    }

    /**
     * @return array{0: string, 1: string}
     */
    private function readUpload(Request $request): array
    {
        if (!empty($_FILES['file']) && is_array($_FILES['file']) && isset($_FILES['file']['tmp_name'])) {
            $f = $_FILES['file'];
            $err = (int) ($f['error'] ?? UPLOAD_ERR_NO_FILE);
            if ($err !== UPLOAD_ERR_OK) {
                Response::error('Échec de l\'upload (code ' . $err . ')', 422);
            }
            $bytes = file_get_contents((string) $f['tmp_name']) ?: '';
            $name = (string) ($f['name'] ?? 'document');
            if (strlen($bytes) > self::MAX_BYTES) {
                Response::error('Fichier trop volumineux (max 25 Mo)', 413);
            }
            return [$bytes, $name];
        }

        $contentType = (string) ($request->server['CONTENT_TYPE'] ?? '');
        if (str_starts_with($contentType, 'application/json')) {
            $body = $request->json();
            $b64 = (string) ($body['file_base64'] ?? '');
            $name = (string) ($body['file_name'] ?? 'document');
            if ($b64 === '') {
                Response::error('file_base64 ou multipart "file" requis', 422);
            }
            $bytes = base64_decode($b64, true);
            if ($bytes === false || $bytes === '') {
                Response::error('file_base64 invalide', 422);
            }
            if (strlen($bytes) > self::MAX_BYTES) {
                Response::error('Fichier trop volumineux (max 25 Mo)', 413);
            }
            return [$bytes, $name];
        }

        Response::error('Aucun fichier fourni', 422);
    }

    private function ensureTempDir(): string
    {
        $dir = dirname(__DIR__, 2) . '/storage/temp';
        if (!is_dir($dir) && !mkdir($dir, 0755, true) && !is_dir($dir)) {
            Response::error('Impossible de créer storage/temp', 500);
        }
        return $dir;
    }

    /**
     * @return list<string> data URIs for each rendered slide
     */
    private function convertPptxToImages(string $sourcePath, string $tempDir, string $uuid): array
    {
        $soffice = $this->findSoffice();
        if ($soffice === null) {
            Response::error(
                'LibreOffice (soffice) introuvable — installez libreoffice ou configurez SOFFICE_PATH pour convertir les présentations.',
                501
            );
        }

        $outDir = $tempDir . '/' . $uuid . '_pptx';
        if (!mkdir($outDir, 0755, true) && !is_dir($outDir)) {
            Response::error('Impossible de créer le dossier de sortie', 500);
        }
        $cmd = sprintf(
            '%s --headless --convert-to pdf --outdir %s %s 2>&1',
            escapeshellarg($soffice),
            escapeshellarg($outDir),
            escapeshellarg($sourcePath)
        );
        @exec($cmd, $output, $code);
        if ($code !== 0) {
            Response::error('Conversion PPTX → PDF échouée', 500);
        }
        $pdfFiles = glob($outDir . '/*.pdf') ?: [];
        if ($pdfFiles === []) {
            Response::error('Aucun PDF généré', 500);
        }
        $pdf = $pdfFiles[0];

        // Render PDF pages to PNG via pdftoppm if present (poppler), else fall back to one image per slide.
        $pdftoppm = $this->findBinary('pdftoppm', ['/usr/bin', '/usr/local/bin', '/opt/homebrew/bin']);
        if ($pdftoppm !== null) {
            $cmd2 = sprintf(
                '%s -r 110 -png %s %s 2>&1',
                escapeshellarg($pdftoppm),
                escapeshellarg($pdf),
                escapeshellarg($outDir . '/slide')
            );
            @exec($cmd2, $o2, $c2);
            if ($c2 === 0) {
                $pngs = glob($outDir . '/slide-*.png') ?: [];
                sort($pngs);
                return array_map(
                    static fn (string $p): string => 'data:image/png;base64,' . base64_encode((string) file_get_contents($p)),
                    $pngs
                );
            }
        }

        // Fallback: ship the PDF as a single "slide" so Flutter can still render via PdfViewer.
        $bytes = (string) file_get_contents($pdf);
        return ['data:application/pdf;base64,' . base64_encode($bytes)];
    }

    private function convertDocxToHtml(string $sourcePath, string $tempDir, string $uuid): string
    {
        $soffice = $this->findSoffice();
        if ($soffice !== null) {
            $outDir = $tempDir . '/' . $uuid . '_docx';
            if (!mkdir($outDir, 0755, true) && !is_dir($outDir)) {
                Response::error('Impossible de créer le dossier de sortie', 500);
            }
            $cmd = sprintf(
                '%s --headless --convert-to html --outdir %s %s 2>&1',
                escapeshellarg($soffice),
                escapeshellarg($outDir),
                escapeshellarg($sourcePath)
            );
            @exec($cmd, $output, $code);
            if ($code === 0) {
                $htmlFiles = glob($outDir . '/*.html') ?: [];
                if ($htmlFiles !== []) {
                    return (string) file_get_contents($htmlFiles[0]);
                }
            }
        }

        if (class_exists(\PhpOffice\PhpWord\IOFactory::class)) {
            try {
                $phpWord = \PhpOffice\PhpWord\IOFactory::load($sourcePath);
                $writer = \PhpOffice\PhpWord\IOFactory::createWriter($phpWord, 'HTML');
                ob_start();
                $writer->save('php://output');
                return (string) ob_get_clean();
            } catch (\Throwable) {
                // fall through to plain-text fallback
            }
        }

        // Last-ditch fallback: best-effort plain text extraction.
        $text = '';
        try {
            $zip = new \ZipArchive();
            if ($zip->open($sourcePath) === true) {
                $xml = $zip->getFromName('word/document.xml') ?: '';
                $zip->close();
                $text = trim(strip_tags(str_replace(['<w:p>', '</w:p>'], ['', "\n"], $xml)));
            }
        } catch (\Throwable) {
            // ignore
        }
        return '<pre>' . htmlspecialchars($text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8') . '</pre>';
    }

    /**
     * @return list<list<string>>
     */
    private function convertSpreadsheet(string $sourcePath): array
    {
        if (!class_exists(\PhpOffice\PhpSpreadsheet\IOFactory::class)) {
            Response::error('PhpSpreadsheet n\'est pas installé', 501);
        }
        try {
            $reader = \PhpOffice\PhpSpreadsheet\IOFactory::createReaderForFile($sourcePath);
            $reader->setReadDataOnly(true);
            $book = $reader->load($sourcePath);
            $sheet = $book->getActiveSheet();
            $rows = [];
            foreach ($sheet->toArray(null, true, true, false) as $r) {
                $row = [];
                foreach ($r as $cell) {
                    $row[] = $cell === null ? '' : (string) $cell;
                }
                $rows[] = $row;
            }
            return $rows;
        } catch (\Throwable) {
            Response::error('Lecture XLSX échouée', 500);
        }
    }

    private function findSoffice(): ?string
    {
        $env = trim((string) ($_ENV['SOFFICE_PATH'] ?? ''));
        if ($env !== '' && is_executable($env)) {
            return $env;
        }
        return $this->findBinary('soffice', [
            '/usr/bin',
            '/usr/local/bin',
            '/opt/homebrew/bin',
            '/Applications/LibreOffice.app/Contents/MacOS',
        ]);
    }

    /**
     * @param list<string> $paths
     */
    private function findBinary(string $name, array $paths): ?string
    {
        foreach ($paths as $p) {
            $full = rtrim($p, '/') . '/' . $name;
            if (is_executable($full)) {
                return $full;
            }
        }
        $which = @shell_exec('command -v ' . escapeshellarg($name) . ' 2>/dev/null');
        if (is_string($which) && trim($which) !== '' && is_executable(trim($which))) {
            return trim($which);
        }
        return null;
    }

    private function cleanupArtifacts(string $tempDir, string $uuid): void
    {
        $candidates = glob($tempDir . '/' . $uuid . '*') ?: [];
        foreach ($candidates as $c) {
            if (is_dir($c)) {
                $this->rrmdir($c);
            } elseif (is_file($c)) {
                @unlink($c);
            }
        }
    }

    private function rrmdir(string $dir): void
    {
        $items = @scandir($dir) ?: [];
        foreach ($items as $i) {
            if ($i === '.' || $i === '..') {
                continue;
            }
            $full = $dir . '/' . $i;
            if (is_dir($full)) {
                $this->rrmdir($full);
            } else {
                @unlink($full);
            }
        }
        @rmdir($dir);
    }
}
