-- Upgrade live courses from Agora-based schema to self-hosted HLS.
-- MySQL 8+

SET NAMES utf8mb4;

ALTER TABLE live_courses
  ADD COLUMN IF NOT EXISTS stream_key VARCHAR(100) NULL AFTER end_date,
  ADD COLUMN IF NOT EXISTS playback_url VARCHAR(512) NULL AFTER channel_name;

-- Backfill stream_key from previous channel_name if needed.
UPDATE live_courses
SET stream_key = COALESCE(NULLIF(stream_key, ''), NULLIF(channel_name, ''), CONCAT('course_', id))
WHERE stream_key IS NULL OR stream_key = '';

-- Backfill playback_url from stream_key.
UPDATE live_courses
SET playback_url = CONCAT('/hls/', stream_key, '.m3u8')
WHERE (playback_url IS NULL OR playback_url = '')
  AND stream_key IS NOT NULL
  AND stream_key <> '';

-- Normalize legacy statuses to OFFLINE/LIVE.
UPDATE live_courses
SET status = CASE
  WHEN LOWER(status) = 'live' THEN 'LIVE'
  ELSE 'OFFLINE'
END;

ALTER TABLE live_courses
  MODIFY COLUMN stream_key VARCHAR(100) NOT NULL,
  MODIFY COLUMN playback_url VARCHAR(512) NOT NULL,
  MODIFY COLUMN status ENUM('OFFLINE', 'LIVE') NOT NULL DEFAULT 'OFFLINE';

-- Keep channel_name for backward compatibility and mirror stream_key.
UPDATE live_courses SET channel_name = stream_key WHERE channel_name IS NULL OR channel_name = '';

ALTER TABLE live_courses
  ADD UNIQUE KEY uq_live_courses_stream_key (stream_key);
