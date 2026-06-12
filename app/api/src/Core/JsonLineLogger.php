<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class JsonLineLogger
{
    /**
     * @param array<string, mixed> $entry
     */
    public static function write(string $fileName, array $entry): void
    {
        $dir = dirname(__DIR__, 2) . '/storage/logs';
        if (!is_dir($dir)) {
            @mkdir($dir, 0755, true);
        }
        if (!is_dir($dir) || !is_writable($dir)) {
            return;
        }
        if (!isset($entry['timestamp'])) {
            $entry['timestamp'] = date('c');
        }
        $line = json_encode($entry, JSON_UNESCAPED_UNICODE);
        if (!is_string($line)) {
            return;
        }
        @file_put_contents($dir . '/' . $fileName, $line . PHP_EOL, FILE_APPEND | LOCK_EX);
    }
}
