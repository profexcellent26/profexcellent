<?php

declare(strict_types=1);

$root = dirname(__DIR__);
require $root . '/bootstrap.php';

use ProfExcellent\Core\App;
use ProfExcellent\Core\CorsMiddleware;

CorsMiddleware::apply();
CorsMiddleware::handlePreflight();

try {
    (new App($root))->run();
} catch (Throwable $e) {
    $debug = filter_var($_ENV['APP_DEBUG'] ?? 'false', FILTER_VALIDATE_BOOLEAN);
    http_response_code(500);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode([
        'success' => false,
        'message' => $debug ? $e->getMessage() : 'Internal server error',
        'errors' => (object) [],
    ], JSON_UNESCAPED_UNICODE);
}
