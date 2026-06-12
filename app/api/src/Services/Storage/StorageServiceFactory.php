<?php

declare(strict_types=1);

namespace ProfExcellent\Services\Storage;

final class StorageServiceFactory
{
    public static function makeFromEnv(): StorageServiceInterface
    {
        $driver = strtolower(trim((string) ($_ENV['LIVE_STORAGE_DRIVER'] ?? 'local')));
        if ($driver === 's3') {
            return new S3StorageService();
        }

        return new LocalStorageService();
    }
}
