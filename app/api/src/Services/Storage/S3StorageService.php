<?php

declare(strict_types=1);

namespace ProfExcellent\Services\Storage;

final class S3StorageService implements StorageServiceInterface
{
    private string $bucket;
    private string $region;
    private string $key;
    private string $secret;
    private string $endpoint;

    public function __construct()
    {
        $this->bucket = trim((string) ($_ENV['S3_BUCKET'] ?? ''));
        $this->region = trim((string) ($_ENV['S3_REGION'] ?? 'us-east-1'));
        $this->key = trim((string) ($_ENV['S3_KEY'] ?? ''));
        $this->secret = trim((string) ($_ENV['S3_SECRET'] ?? ''));
        $this->endpoint = rtrim((string) ($_ENV['S3_ENDPOINT'] ?? ''), '/');
    }

    private function configured(): bool
    {
        return $this->bucket !== '' && $this->key !== '' && $this->secret !== '';
    }

    private function host(): string
    {
        if ($this->endpoint !== '') {
            $parts = parse_url($this->endpoint);
            return (string) ($parts['host'] ?? '');
        }
        return $this->bucket . '.s3.' . $this->region . '.amazonaws.com';
    }

    private function baseUrl(): string
    {
        if ($this->endpoint !== '') {
            return $this->endpoint . '/' . $this->bucket;
        }
        return 'https://' . $this->bucket . '.s3.' . $this->region . '.amazonaws.com';
    }

    private function signingKey(string $date): string
    {
        $kDate = hash_hmac('sha256', $date, 'AWS4' . $this->secret, true);
        $kRegion = hash_hmac('sha256', $this->region, $kDate, true);
        $kService = hash_hmac('sha256', 's3', $kRegion, true);
        return hash_hmac('sha256', 'aws4_request', $kService, true);
    }

    private function canonicalUri(string $objectKey): string
    {
        $parts = array_map('rawurlencode', array_values(array_filter(explode('/', ltrim($objectKey, '/')), static fn ($p) => $p !== '')));
        return '/' . implode('/', $parts);
    }

    private function uploadFile(string $objectKey, string $localPath): bool
    {
        if (!$this->configured()) {
            return false;
        }
        $body = @file_get_contents($localPath);
        if (!is_string($body)) {
            return false;
        }
        $payloadHash = hash('sha256', $body);
        $amzDate = gmdate('Ymd\THis\Z');
        $date = gmdate('Ymd');
        $uri = $this->canonicalUri($objectKey);
        $host = $this->host();
        $canonicalHeaders = "host:{$host}\n" . "x-amz-content-sha256:{$payloadHash}\n" . "x-amz-date:{$amzDate}\n";
        $signedHeaders = 'host;x-amz-content-sha256;x-amz-date';
        $canonicalRequest = "PUT\n{$uri}\n\n{$canonicalHeaders}\n{$signedHeaders}\n{$payloadHash}";
        $scope = "{$date}/{$this->region}/s3/aws4_request";
        $stringToSign = "AWS4-HMAC-SHA256\n{$amzDate}\n{$scope}\n" . hash('sha256', $canonicalRequest);
        $signature = hash_hmac('sha256', $stringToSign, $this->signingKey($date));
        $auth = 'AWS4-HMAC-SHA256 Credential=' . $this->key . '/' . $scope . ', SignedHeaders=' . $signedHeaders . ', Signature=' . $signature;

        $url = $this->baseUrl() . $uri;
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_CUSTOMREQUEST => 'PUT',
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER => [
                'Host: ' . $host,
                'x-amz-content-sha256: ' . $payloadHash,
                'x-amz-date: ' . $amzDate,
                'Authorization: ' . $auth,
                'Content-Type: application/octet-stream',
            ],
            CURLOPT_POSTFIELDS => $body,
            CURLOPT_TIMEOUT => 30,
        ]);
        curl_exec($ch);
        $http = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
        curl_close($ch);
        return $http >= 200 && $http < 300;
    }

    public function offloadRecording(string $localDir, string $indexRelativePath): array
    {
        if (!$this->configured() || !is_dir($localDir)) {
            return [
                'storage_type' => 'local',
                'file_path' => $indexRelativePath,
                'uploaded_files' => 0,
            ];
        }
        $uploaded = 0;
        $basePrefix = trim(dirname(ltrim($indexRelativePath, '/')), '/');
        $indexKey = trim(ltrim($indexRelativePath, '/'), '/');
        $indexUploaded = false;
        $it = new \RecursiveIteratorIterator(
            new \RecursiveDirectoryIterator($localDir, \FilesystemIterator::SKIP_DOTS)
        );
        foreach ($it as $file) {
            /** @var \SplFileInfo $file */
            if (!$file->isFile()) {
                continue;
            }
            $local = $file->getPathname();
            $relative = ltrim(str_replace('\\', '/', substr($local, strlen($localDir))), '/');
            $objectKey = trim($basePrefix . '/' . $relative, '/');
            if ($this->uploadFile($objectKey, $local)) {
                ++$uploaded;
                if ($objectKey === $indexKey) {
                    $indexUploaded = true;
                }
            }
        }
        if (!$indexUploaded) {
            return [
                'storage_type' => 'local',
                'file_path' => $indexRelativePath,
                'uploaded_files' => $uploaded,
            ];
        }
        $publicUrl = rtrim($this->baseUrl(), '/') . $this->canonicalUri($indexKey);

        return [
            'storage_type' => 's3',
            'file_path' => $publicUrl,
            'uploaded_files' => $uploaded,
        ];
    }

    public function signedReplayUrl(string $filePath, int $ttlSeconds): string
    {
        if (!$this->configured()) {
            return $filePath;
        }
        $path = trim($filePath);
        if ($path === '') {
            return $filePath;
        }
        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            $parts = parse_url($path);
            $objectKey = ltrim((string) ($parts['path'] ?? ''), '/');
            if ($this->endpoint !== '' && str_starts_with($objectKey, $this->bucket . '/')) {
                $objectKey = substr($objectKey, strlen($this->bucket) + 1);
            }
        } else {
            $objectKey = ltrim($path, '/');
        }
        if ($objectKey === '') {
            return $filePath;
        }

        $expires = max(60, $ttlSeconds);
        $amzDate = gmdate('Ymd\THis\Z');
        $date = gmdate('Ymd');
        $scope = "{$date}/{$this->region}/s3/aws4_request";
        $uri = $this->canonicalUri($objectKey);
        $host = $this->host();

        $query = [
            'X-Amz-Algorithm' => 'AWS4-HMAC-SHA256',
            'X-Amz-Credential' => $this->key . '/' . $scope,
            'X-Amz-Date' => $amzDate,
            'X-Amz-Expires' => (string) $expires,
            'X-Amz-SignedHeaders' => 'host',
        ];
        ksort($query);
        $canonicalQuery = http_build_query($query, '', '&', PHP_QUERY_RFC3986);
        $canonicalRequest = "GET\n{$uri}\n{$canonicalQuery}\nhost:{$host}\n\nhost\nUNSIGNED-PAYLOAD";
        $stringToSign = "AWS4-HMAC-SHA256\n{$amzDate}\n{$scope}\n" . hash('sha256', $canonicalRequest);
        $signature = hash_hmac('sha256', $stringToSign, $this->signingKey($date));
        $query['X-Amz-Signature'] = $signature;
        $signedQuery = http_build_query($query, '', '&', PHP_QUERY_RFC3986);
        return rtrim($this->baseUrl(), '/') . $uri . '?' . $signedQuery;
    }
}
