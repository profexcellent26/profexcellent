<?php

declare(strict_types=1);

namespace ProfExcellent\Workers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\RedisQueue;
use ProfExcellent\Services\Storage\StorageServiceFactory;

final class LiveJobsWorker
{
    private const QUEUE_KEY = 'queue:live:jobs';
    private const DEFAULT_JOB_RETRIES = 3;

    private function hlsRoot(): string
    {
        return rtrim((string) ($_ENV['LIVE_HLS_ROOT'] ?? '/var/www/hls'), '/');
    }

    private function recordingsRoot(): string
    {
        return rtrim((string) ($_ENV['LIVE_RECORDINGS_ROOT'] ?? '/var/www/recordings'), '/');
    }

    private function retentionDays(): int
    {
        return max(1, (int) ($_ENV['LIVE_RECORDINGS_RETENTION_DAYS'] ?? 30));
    }

    private function maxJobRetries(): int
    {
        return max(1, (int) ($_ENV['LIVE_JOB_MAX_RETRIES'] ?? self::DEFAULT_JOB_RETRIES));
    }

    private function offloadEnabled(): bool
    {
        $raw = strtolower(trim((string) ($_ENV['LIVE_OFFLOAD_TO_COLD_STORAGE'] ?? '1')));
        return in_array($raw, ['1', 'true', 'yes', 'on'], true);
    }

    public function runLoop(): void
    {
        while (true) {
            $job = RedisQueue::popBlocking(self::QUEUE_KEY, 5);
            if ($job === null) {
                continue;
            }
            $this->handle($job);
        }
    }

    /**
     * @param array<string, mixed> $job
     */
    public function handle(array $job): void
    {
        $type = (string) ($job['type'] ?? '');
        try {
            switch ($type) {
                case 'finalize_recording':
                    $this->finalizeRecording((int) ($job['recording_id'] ?? 0), (string) ($job['stream_key'] ?? ''));
                    break;
                case 'cleanup_old_segments':
                    $this->cleanupOldRecordings();
                    break;
                case 'analytics_aggregation':
                    $this->aggregateAnalytics((string) ($job['stream_key'] ?? ''));
                    break;
                case 'move_to_cold_storage':
                    $this->moveToColdStorage(
                        (int) ($job['recording_id'] ?? 0),
                        (bool) ($job['delete_local'] ?? false)
                    );
                    break;
                default:
                    $this->log('unknown_job', ['job' => $job]);
                    break;
            }
        } catch (\Throwable $e) {
            $this->retryJob($job, $e->getMessage());
            $this->log('job_error', [
                'type' => $type,
                'error' => $e->getMessage(),
                'job' => $job,
            ]);
        }
    }

    /**
     * @param array<string,mixed> $job
     */
    private function retryJob(array $job, string $error): void
    {
        $attempt = (int) ($job['attempt'] ?? 0) + 1;
        if ($attempt > $this->maxJobRetries()) {
            $this->log('job_retry_exhausted', [
                'type' => (string) ($job['type'] ?? ''),
                'error' => $error,
                'job' => $job,
            ]);
            return;
        }
        $job['attempt'] = $attempt;
        $job['last_error'] = $error;
        $job['retry_at'] = time();
        RedisQueue::push(self::QUEUE_KEY, $job);
        $this->log('job_requeued', [
            'type' => (string) ($job['type'] ?? ''),
            'attempt' => $attempt,
            'error' => $error,
        ]);
    }

    private function finalizeRecording(int $recordingId, string $streamKey): void
    {
        if ($recordingId < 1 || trim($streamKey) === '') {
            return;
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT * FROM live_recordings WHERE id = ? LIMIT 1');
        $st->execute([$recordingId]);
        $rec = $st->fetch();
        if (!$rec) {
            return;
        }

        $sourceDir = $this->hlsRoot() . '/' . $streamKey;
        $targetPlaylist = (string) ($rec['file_path'] ?? '');
        $targetDir = $this->recordingsRoot() . '/' . trim(dirname($targetPlaylist), '/');
        if (!is_dir($targetDir) && !mkdir($targetDir, 0755, true) && !is_dir($targetDir)) {
            throw new \RuntimeException('cannot_create_target_dir');
        }

        $moved = 0;
        if (is_dir($sourceDir)) {
            $items = scandir($sourceDir) ?: [];
            foreach ($items as $file) {
                if ($file === '.' || $file === '..') {
                    continue;
                }
                if (!str_ends_with($file, '.m3u8') && !str_ends_with($file, '.ts')) {
                    continue;
                }
                $src = $sourceDir . '/' . $file;
                $dst = $targetDir . '/' . $file;
                if (@rename($src, $dst) || @copy($src, $dst)) {
                    ++$moved;
                }
            }
        }

        $readyPlaylist = $targetDir . '/index.m3u8';
        if (!file_exists($readyPlaylist)) {
            $m3u8Files = glob($targetDir . '/*.m3u8') ?: [];
            if ($m3u8Files !== []) {
                @rename($m3u8Files[0], $readyPlaylist);
            }
        }
        $relativeReady = '/' . trim(dirname($targetPlaylist), '/') . '/index.m3u8';
        $status = file_exists($readyPlaylist) ? 'ready' : 'processing';
        $pdo->prepare(
            'UPDATE live_recordings
             SET status = ?, file_path = ?
             WHERE id = ?'
        )->execute([$status, $relativeReady, $recordingId]);

        if ($status === 'ready' && $this->offloadEnabled()) {
            RedisQueue::push(self::QUEUE_KEY, [
                'type' => 'move_to_cold_storage',
                'recording_id' => $recordingId,
                'delete_local' => true,
                'requested_at' => time(),
            ]);
        }

        $this->log('finalize_recording', [
            'recording_id' => $recordingId,
            'stream_key' => $streamKey,
            'moved_files' => $moved,
            'status' => $status,
        ]);
    }

    private function cleanupOldRecordings(): void
    {
        $pdo = Database::pdo();
        $days = $this->retentionDays();
        $st = $pdo->prepare(
            'SELECT id, file_path, storage_type FROM live_recordings
             WHERE status = ? AND ended_at IS NOT NULL
               AND ended_at < (NOW() - INTERVAL ? DAY)'
        );
        $st->execute(['ready', $days]);
        $rows = $st->fetchAll();
        $deleted = 0;
        foreach ($rows as $row) {
            $path = (string) ($row['file_path'] ?? '');
            if ($path === '') {
                continue;
            }
            $storageType = strtolower((string) ($row['storage_type'] ?? 'local'));
            if ($storageType === 'local') {
                $dir = $this->recordingsRoot() . '/' . trim(dirname($path), '/');
                $deleted += $this->deleteDirectory($dir);
            }
            $pdo->prepare('DELETE FROM live_recordings WHERE id = ?')->execute([(int) $row['id']]);
        }
        $this->log('cleanup_old_segments', ['deleted_entries' => count($rows), 'deleted_files' => $deleted]);
    }

    private function aggregateAnalytics(string $streamKey): void
    {
        $pdo = Database::pdo();
        if (trim($streamKey) === '' || $streamKey === '*') {
            $rows = $pdo->query(
                'SELECT stream_key, COUNT(DISTINCT user_id) AS viewers
                 FROM live_sessions
                 GROUP BY stream_key'
            )->fetchAll();
            foreach ($rows as $row) {
                $this->log('analytics_aggregation', [
                    'stream_key' => (string) ($row['stream_key'] ?? ''),
                    'unique_viewers' => (int) ($row['viewers'] ?? 0),
                ]);
            }
            return;
        }
        $st = $pdo->prepare(
            'SELECT COUNT(DISTINCT user_id) AS viewers
             FROM live_sessions
             WHERE stream_key = ?'
        );
        $st->execute([$streamKey]);
        $viewers = (int) ($st->fetchColumn() ?: 0);
        $this->log('analytics_aggregation', [
            'stream_key' => $streamKey,
            'unique_viewers' => $viewers,
        ]);
    }

    private function moveToColdStorage(int $recordingId, bool $deleteLocal): void
    {
        if ($recordingId < 1) {
            return;
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare('SELECT id, stream_key, file_path, status, storage_type FROM live_recordings WHERE id = ? LIMIT 1');
        $st->execute([$recordingId]);
        $rec = $st->fetch();
        if (!$rec) {
            return;
        }
        if ((string) ($rec['status'] ?? '') !== 'ready') {
            return;
        }
        if (strtolower((string) ($rec['storage_type'] ?? 'local')) === 's3') {
            return;
        }
        $indexRelative = (string) ($rec['file_path'] ?? '');
        $localDir = $this->recordingsRoot() . '/' . trim(dirname($indexRelative), '/');
        if (!is_dir($localDir)) {
            throw new \RuntimeException('recording_dir_missing');
        }

        $storage = StorageServiceFactory::makeFromEnv();
        $result = $storage->offloadRecording($localDir, $indexRelative);
        if (($result['storage_type'] ?? 'local') !== 's3') {
            $this->log('cold_storage_skipped', [
                'recording_id' => $recordingId,
                'reason' => 'storage_driver_not_s3_or_upload_failed',
            ]);
            return;
        }
        $newPath = (string) ($result['file_path'] ?? '');
        if ($newPath === '') {
            throw new \RuntimeException('offload_empty_path');
        }
        $pdo->prepare(
            'UPDATE live_recordings SET file_path = ?, storage_type = ? WHERE id = ?'
        )->execute([$newPath, 's3', $recordingId]);

        if ($deleteLocal) {
            $this->deleteDirectory($localDir);
        }
        $this->log('move_to_cold_storage', [
            'recording_id' => $recordingId,
            'stream_key' => (string) ($rec['stream_key'] ?? ''),
            'storage_type' => 's3',
            'uploaded_files' => (int) ($result['uploaded_files'] ?? 0),
            'deleted_local' => $deleteLocal,
        ]);
    }

    private function deleteDirectory(string $dir): int
    {
        if (!is_dir($dir)) {
            return 0;
        }
        $count = 0;
        $items = scandir($dir) ?: [];
        foreach ($items as $item) {
            if ($item === '.' || $item === '..') {
                continue;
            }
            $p = $dir . '/' . $item;
            if (is_dir($p)) {
                $count += $this->deleteDirectory($p);
            } else {
                if (@unlink($p)) {
                    ++$count;
                }
            }
        }
        @rmdir($dir);
        return $count;
    }

    /**
     * @param array<string, mixed> $payload
     */
    private function log(string $event, array $payload): void
    {
        JsonLineLogger::write('live-worker.log', array_merge([
            'event' => $event,
            'timestamp' => date('c'),
        ], $payload));
    }
}
