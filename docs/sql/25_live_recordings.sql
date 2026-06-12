-- Live recordings metadata
-- MySQL 8+

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS live_recordings (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  stream_key VARCHAR(100) NOT NULL,
  title VARCHAR(255) NOT NULL,
  started_at DATETIME NOT NULL,
  ended_at DATETIME NULL,
  duration INT UNSIGNED NOT NULL DEFAULT 0,
  file_path VARCHAR(1024) NOT NULL,
  storage_type ENUM('local', 's3') NOT NULL DEFAULT 'local',
  created_by BIGINT UNSIGNED NOT NULL,
  status ENUM('recording', 'processing', 'ready') NOT NULL DEFAULT 'recording',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_live_recordings_stream_key (stream_key),
  KEY idx_live_recordings_status (status),
  KEY idx_live_recordings_started_at (started_at),
  CONSTRAINT fk_live_recordings_created_by FOREIGN KEY (created_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
