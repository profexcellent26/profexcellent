-- Live viewers analytics sessions table
-- MySQL 8+

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS live_sessions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  stream_key VARCHAR(100) NOT NULL,
  joined_at DATETIME NOT NULL,
  last_ping DATETIME NOT NULL,
  left_at DATETIME NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_live_sessions_user_id (user_id),
  KEY idx_live_sessions_stream_key (stream_key),
  KEY idx_live_sessions_last_ping (last_ping),
  KEY idx_live_sessions_stream_last_ping (stream_key, last_ping),
  KEY idx_live_sessions_user_stream (user_id, stream_key),
  CONSTRAINT fk_live_sessions_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
