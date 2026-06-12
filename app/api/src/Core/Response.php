<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class Response
{
    private static ?string $requestId = null;

    public static function setRequestId(string $requestId): void
    {
        self::$requestId = trim($requestId) !== '' ? trim($requestId) : null;
    }

    /**
     * @param array<string, mixed> $data
     */
    public static function json(array $data, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        if (self::$requestId !== null) {
            header('X-Request-ID: ' . self::$requestId);
        }
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
        exit;
    }

    /**
     * Success: `{"success": true, "data": {...}}` — object payload (detail, create, etc.).
     *
     * @param array<string, mixed> $data
     */
    public static function success(array $data, int $status = 200): never
    {
        self::json(['success' => true, 'data' => $data], $status);
    }

    /**
     * Paginated list: `{"success": true, "data": [...], "meta": {"current_page": n, "last_page": m}}`.
     *
     * @param list<array<string, mixed>> $items
     * @param array<string, mixed>       $meta
     */
    public static function successList(array $items, array $meta, int $status = 200): never
    {
        self::json([
            'success' => true,
            'data' => $items,
            'meta' => $meta,
        ], $status);
    }

    /**
     * Error: `{"success": false, "message": "...", "errors": {...}}`
     *
     * @param array<string, list<string>> $errors Field-keyed validation errors; use `[]` for non-field failures.
     */
    public static function error(string $message, int $status = 400, array $errors = []): never
    {
        self::json([
            'success' => false,
            'message' => $message,
            'errors' => $errors === [] ? (object) [] : $errors,
        ], $status);
    }

    public static function pdf(string $binary, string $filename): never
    {
        http_response_code(200);
        header('Content-Type: application/pdf');
        if (self::$requestId !== null) {
            header('X-Request-ID: ' . self::$requestId);
        }
        header('Content-Disposition: inline; filename="' . str_replace('"', '', $filename) . '"');
        header('Content-Length: ' . (string) strlen($binary));
        echo $binary;
        exit;
    }

    public static function html(string $body, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: text/html; charset=utf-8');
        if (self::$requestId !== null) {
            header('X-Request-ID: ' . self::$requestId);
        }
        echo $body;
        exit;
    }
}
