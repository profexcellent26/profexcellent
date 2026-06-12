<?php

declare(strict_types=1);

namespace ProfExcellent\Services\Storage;

interface StorageServiceInterface
{
    /**
     * Upload / move recording folder and return storage metadata.
     *
     * @return array{storage_type:string,file_path:string,uploaded_files:int}
     */
    public function offloadRecording(string $localDir, string $indexRelativePath): array;

    /**
     * Build signed playback URL for a recording index playlist.
     */
    public function signedReplayUrl(string $filePath, int $ttlSeconds): string;
}
