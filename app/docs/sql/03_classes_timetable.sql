-- ProfExcellent: subjects, class subjects, rooms, timetable (multi-tenant)
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS subjects (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(191) NOT NULL,
  code VARCHAR(64) NULL,
  color_hex VARCHAR(16) NOT NULL DEFAULT '#4F46E5',
  description TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_subjects_school (school_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rooms (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(191) NOT NULL,
  capacity INT UNSIGNED NULL,
  type ENUM('classroom','lab','gym','library') NOT NULL DEFAULT 'classroom',
  floor VARCHAR(32) NULL,
  building VARCHAR(128) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_rooms_school (school_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Requires classes from 02_students.sql (school_id, id composite PK)
CREATE TABLE IF NOT EXISTS class_subjects (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  class_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  teacher_id BIGINT UNSIGNED NULL,
  hours_per_week DECIMAL(4,1) NULL,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_class_subject (school_id, class_id, subject_id),
  KEY idx_class_subjects_class (school_id, class_id),
  CONSTRAINT fk_cs_subject FOREIGN KEY (school_id, subject_id)
    REFERENCES subjects (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_cs_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS timetable_slots (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  class_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  teacher_id BIGINT UNSIGNED NULL,
  room_id BIGINT UNSIGNED NULL,
  day_of_week TINYINT UNSIGNED NOT NULL COMMENT '1=Mon .. 5=Fri',
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  academic_year VARCHAR(32) NOT NULL,
  semester VARCHAR(32) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_slot_class (school_id, class_id, day_of_week, start_time, academic_year),
  UNIQUE KEY uq_slot_teacher (school_id, teacher_id, day_of_week, start_time, academic_year),
  UNIQUE KEY uq_slot_room (school_id, room_id, day_of_week, start_time, academic_year),
  KEY idx_timetable_class (school_id, class_id),
  KEY idx_timetable_teacher (school_id, teacher_id),
  CONSTRAINT fk_ts_subject FOREIGN KEY (school_id, subject_id)
    REFERENCES subjects (school_id, id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_ts_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ts_room FOREIGN KEY (school_id, room_id)
    REFERENCES rooms (school_id, id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS timetable_changes (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  slot_id BIGINT UNSIGNED NOT NULL,
  change_date DATE NOT NULL,
  original_teacher_id BIGINT UNSIGNED NULL,
  substitute_teacher_id BIGINT UNSIGNED NULL,
  reason VARCHAR(512) NULL,
  notified TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_tt_changes_slot (school_id, slot_id),
  CONSTRAINT fk_ttc_slot FOREIGN KEY (school_id, slot_id)
    REFERENCES timetable_slots (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
