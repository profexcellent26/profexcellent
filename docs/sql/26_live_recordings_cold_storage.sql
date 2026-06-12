-- Add cold storage metadata for recordings
-- MySQL 8+

SET NAMES utf8mb4;

ALTER TABLE live_recordings
  ADD COLUMN IF NOT EXISTS storage_type ENUM('local', 's3') NOT NULL DEFAULT 'local' AFTER file_path;
