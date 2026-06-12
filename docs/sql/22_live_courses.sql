-- ProfExcellent — Live courses (self-hosted HLS) — MySQL 8+
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS live_courses (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(255) NOT NULL,
  title_en VARCHAR(255) NULL,
  title_ar VARCHAR(255) NULL,
  description LONGTEXT NULL,
  teacher_id BIGINT UNSIGNED NOT NULL COMMENT 'FK users (prof user)',
  niveau_id BIGINT UNSIGNED NOT NULL,
  matiere_id BIGINT UNSIGNED NOT NULL,
  start_date DATETIME NOT NULL,
  end_date DATETIME NOT NULL,
  stream_key VARCHAR(100) NOT NULL,
  channel_name VARCHAR(100) NULL COMMENT 'Deprecated alias of stream_key for backward compatibility',
  playback_url VARCHAR(512) NOT NULL COMMENT 'Usually /hls/{stream_key}.m3u8',
  thumbnail_url VARCHAR(512) NULL,
  status ENUM('OFFLINE', 'LIVE') NOT NULL DEFAULT 'OFFLINE',
  max_participants INT NOT NULL DEFAULT 100,
  created_by BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_live_courses_stream_key (stream_key),
  KEY idx_lc_school_status (school_id, status),
  KEY idx_lc_school_start (school_id, start_date),
  KEY idx_lc_teacher_start (teacher_id, start_date),
  CONSTRAINT fk_live_courses_school FOREIGN KEY (school_id) REFERENCES centre(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_live_courses_teacher FOREIGN KEY (teacher_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_live_courses_niveau FOREIGN KEY (niveau_id) REFERENCES niveaux_scolaires(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_live_courses_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_live_courses_created_by FOREIGN KEY (created_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS live_course_enrollments (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  live_course_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  enrolled_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  attended TINYINT(1) NOT NULL DEFAULT 0,
  joined_at DATETIME NULL,
  left_at DATETIME NULL,
  UNIQUE KEY uq_live_enrollment (live_course_id, user_id),
  KEY idx_lce_user (user_id),
  CONSTRAINT fk_lce_course FOREIGN KEY (live_course_id) REFERENCES live_courses(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_lce_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS live_course_notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  live_course_id BIGINT UNSIGNED NOT NULL,
  type ENUM('reminder_10min', 'started', 'finished') NOT NULL,
  sent_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  recipients_count INT NOT NULL DEFAULT 0,
  KEY idx_lcn_course_type (live_course_id, type),
  CONSTRAINT fk_lcn_course FOREIGN KEY (live_course_id) REFERENCES live_courses(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
