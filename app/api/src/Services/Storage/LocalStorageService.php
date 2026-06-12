<?php

declare(strict_types=1);

namespace ProfExcellent\Services\Storage;

final class LocalStorageService implements StorageServiceInterface
{
    public function offloadRecording(string $localDir, string $indexRelativePath): array
    {
        return [
            'storage_type' => 'local',
            'file_path' => $indexRelativePath,
            'uploaded_files' => 0,
        ];
    }

    public function signedReplayUrl(string $filePath, int $ttlSeconds): string
    {
        // Local playback uses API/NGINX auth_request signature flow, so file path is returned as-is.
        return $filePath;
    }
}
