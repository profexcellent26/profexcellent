<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers\V2;

use ProfExcellent\Core\JsonLineLogger;
use ProfExcellent\Core\RedisQueue;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

final class InternalLiveMaintenanceController
{
    private function validateSecret(Request $request): void
    {
        $expected = trim((string) ($_ENV['INTERNAL_API_SECRET'] ?? $_ENV['LIVE_AUTH_INTERNAL_SECRET'] ?? ''));
        if ($expected === '') {
            Response::error('Internal secret missing', 503);
        }
        $provided = trim((string) ($request->header('X-Internal-Secret') ?? ''));
        if (!hash_equals($expected, $provided)) {
            Response::error('Forbidden', 403);
        }
    }

    private function log(Request $request, string $event, array $extra = []): void
    {
        JsonLineLogger::write('live-maintenance.log', array_merge([
            'event' => $event,
            'request_id' => $request->requestId,
            'ip' => (string) ($request->server['REMOTE_ADDR'] ?? 'unknown'),
            'route' => $request->path,
            'timestamp' => date('c'),
        ], $extra));
    }

    public function run(Request $request): void
    {
        $this->validateSecret($request);

        $jobs = [
            ['type' => 'cleanup_old_segments', 'requested_at' => time()],
            ['type' => 'analytics_aggregation', 'stream_key' => '*', 'requested_at' => time()],
        ];
        $enqueued = 0;
        foreach ($jobs as $job) {
            if (RedisQueue::push('queue:live:jobs', $job)) {
                ++$enqueued;
            }
        }

        $this->log($request, 'maintenance_enqueued', [
            'jobs_count' => $enqueued,
            'jobs' => $jobs,
        ]);

        Response::success([
            'ok' => true,
            'enqueued' => $enqueued,
            'jobs' => $jobs,
        ]);
    }
}
