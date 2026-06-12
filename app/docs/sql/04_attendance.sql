-- ProfExcellent — Slice 6: Attendance (MySQL 8+, composite tenant keys)
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS attendance_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  class_id BIGINT UNSIGNED NOT NULL,
  teacher_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NULL,
  session_date DATE NOT NULL,
  start_time TIME NULL,
  end_time TIME NULL,
  type ENUM('daily','subject-based') NOT NULL DEFAULT 'daily',
  status ENUM('open','closed') NOT NULL DEFAULT 'open',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_att_sessions_class_date (school_id, class_id, session_date),
  CONSTRAINT fk_as_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_as_subject FOREIGN KEY (school_id, subject_id)
    REFERENCES subjects (school_id, id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS attendance_records (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  session_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  status ENUM('present','absent','late','excused') NOT NULL,
  arrival_time TIME NULL,
  excuse_reason TEXT NULL,
  marked_by BIGINT UNSIGNED NOT NULL,
  parent_notified TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_att_record_session_student (school_id, session_id, student_id),
  KEY idx_att_records_student (school_id, student_id),
  CONSTRAINT fk_ar_session FOREIGN KEY (school_id, session_id)
    REFERENCES attendance_sessions (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ar_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS attendance_thresholds (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  minimum_percentage DECIMAL(5,2) NOT NULL DEFAULT 75.00,
  alert_at_percentage DECIMAL(5,2) NOT NULL DEFAULT 80.00,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_att_threshold_school (school_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
