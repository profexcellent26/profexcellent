<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

/**
 * Cross-origin headers for Flutter web (admin, teacher, user panels).
 */
final class CorsMiddleware
{
    private const DEFAULT_ORIGINS = [
        'https://admin.profexcellent.net',
        'https://teacher.profexcellent.net',
        'https://user.profexcellent.net',
    ];

    private const ALLOWED_METHODS = 'GET, POST, PUT, DELETE, OPTIONS';

    private const ALLOWED_HEADERS =
        'Content-Type, Authorization, X-Api-Key, x-api-key, X-Locale, x-locale, '
        . 'X-School-Id, x-school-id, X-Requested-With, Accept';

    public static function apply(): void
    {
        $origin = self::resolveAllowedOrigin();
        if ($origin !== null) {
            header('Access-Control-Allow-Origin: ' . $origin);
            header('Vary: Origin');
        }

        header('Access-Control-Allow-Methods: ' . self::ALLOWED_METHODS);
        header('Access-Control-Allow-Headers: ' . self::ALLOWED_HEADERS);
        header('Access-Control-Max-Age: 86400');
    }

    public static function handlePreflight(): void
    {
        if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'OPTIONS') {
            return;
        }

        self::apply();
        http_response_code(204);
        exit;
    }

    private static function resolveAllowedOrigin(): ?string
    {
        $requestOrigin = trim($_SERVER['HTTP_ORIGIN'] ?? '');
        $allowed = self::allowedOrigins();

        if ($requestOrigin !== '' && in_array($requestOrigin, $allowed, true)) {
            return $requestOrigin;
        }

        $envOrigin = trim($_ENV['CORS_ALLOW_ORIGIN'] ?? '');
        if ($envOrigin === '*') {
            return $requestOrigin !== '' ? $requestOrigin : '*';
        }

        if ($envOrigin !== '' && ($requestOrigin === '' || $envOrigin === $requestOrigin)) {
            return $envOrigin;
        }

        return null;
    }

    /**
     * @return list<string>
     */
    private static function allowedOrigins(): array
    {
        $origins = self::DEFAULT_ORIGINS;

        $extra = trim($_ENV['CORS_ALLOW_ORIGINS'] ?? '');
        if ($extra !== '') {
            foreach (explode(',', $extra) as $origin) {
                $origin = trim($origin);
                if ($origin !== '') {
                    $origins[] = $origin;
                }
            }
        }

        $single = trim($_ENV['CORS_ALLOW_ORIGIN'] ?? '');
        if ($single !== '' && $single !== '*') {
            $origins[] = $single;
        }

        return array_values(array_unique($origins));
    }
}
