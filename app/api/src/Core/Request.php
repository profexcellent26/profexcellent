<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class Request
{
    /** @var array<string, mixed>|null */
    public ?array $jsonBody = null;

    public function __construct(
        public readonly string $method,
        public readonly string $path,
        public readonly array $query,
        public readonly array $server,
        public readonly array $headers,
        public readonly string $requestId,
        /** @var array<string, string> */
        public array $routeParams = [],
        /** @var object|null JWT payload stdClass */
        public ?object $user = null,
        public ?int $effectiveSchoolId = null,
    ) {
    }

    public static function fromGlobals(): self
    {
        $uri = $_SERVER['REQUEST_URI'] ?? '/';
        $path = parse_url($uri, PHP_URL_PATH) ?: '/';
        $path = rtrim($path, '/') ?: '/';

        $headers = [];
        foreach ($_SERVER as $k => $v) {
            if (str_starts_with($k, 'HTTP_')) {
                $name = str_replace(' ', '-', ucwords(strtolower(str_replace('_', ' ', substr($k, 5)))));
                $headers[$name] = is_string($v) ? $v : '';
            }
        }
        if (isset($_SERVER['CONTENT_TYPE'])) {
            $headers['Content-Type'] = (string) $_SERVER['CONTENT_TYPE'];
        }
        if (isset($_SERVER['AUTHORIZATION'])) {
            $headers['Authorization'] = (string) $_SERVER['AUTHORIZATION'];
        }
        if (isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) {
            $headers['Authorization'] = (string) $_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
        }
        // Apache may pass Authorization differently
        if (function_exists('apache_request_headers')) {
            foreach (apache_request_headers() ?: [] as $hk => $hv) {
                $headers[$hk] = is_array($hv) ? implode(',', $hv) : (string) $hv;
            }
        }

        return new self(
            strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET'),
            $path,
            $_GET,
            $_SERVER,
            $headers,
            self::createRequestId(),
        );
    }

    private static function createRequestId(): string
    {
        try {
            $bytes = random_bytes(16);
        } catch (\Throwable) {
            return uniqid('req_', true);
        }
        $bytes[6] = chr((ord($bytes[6]) & 0x0f) | 0x40);
        $bytes[8] = chr((ord($bytes[8]) & 0x3f) | 0x80);
        $hex = bin2hex($bytes);

        return sprintf(
            '%s-%s-%s-%s-%s',
            substr($hex, 0, 8),
            substr($hex, 8, 4),
            substr($hex, 12, 4),
            substr($hex, 16, 4),
            substr($hex, 20, 12)
        );
    }

    public function header(string $name): ?string
    {
        foreach ($this->headers as $k => $v) {
            if (strcasecmp($k, $name) === 0) {
                return $v;
            }
        }
        return null;
    }

    public function bearerToken(): ?string
    {
        $auth = $this->header('Authorization') ?? '';
        if (preg_match('/^Bearer\s+(.+)$/i', $auth, $m)) {
            return trim($m[1]);
        }
        return null;
    }

    public function schoolIdHeader(): ?int
    {
        $raw = $this->header('X-School-Id') ?? $this->header('x-school-id');
        if ($raw === null || $raw === '') {
            return null;
        }
        return ctype_digit($raw) ? (int) $raw : null;
    }

    /** @return array<string, mixed> */
    public function json(): array
    {
        if ($this->jsonBody !== null) {
            return $this->jsonBody;
        }
        $raw = file_get_contents('php://input') ?: '';
        if ($raw === '') {
            return $this->jsonBody = [];
        }
        $decoded = json_decode($raw, true);
        if (!is_array($decoded)) {
            Response::error('Invalid JSON body', 400);
        }
        return $this->jsonBody = $decoded;
    }
}
