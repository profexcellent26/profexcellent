-- ProfExcellent — Slice 7: Exams & gradebook (MySQL 8+)
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS academic_periods (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(128) NOT NULL,
  type ENUM('semester','trimester','quarter') NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  academic_year VARCHAR(32) NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_periods_school_year (school_id, academic_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exams (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  class_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  academic_period_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(255) NOT NULL,
  type ENUM('exam','quiz','homework','oral','project') NOT NULL,
  exam_date DATE NOT NULL,
  start_time TIME NULL,
  end_time TIME NULL,
  room_id BIGINT UNSIGNED NULL,
  duration_minutes INT UNSIGNED NULL,
  max_score DECIMAL(6,2) NOT NULL DEFAULT 20.00,
  weight_percentage DECIMAL(5,2) NOT NULL DEFAULT 100.00,
  status ENUM('scheduled','ongoing','completed','cancelled') NOT NULL DEFAULT 'scheduled',
  created_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_exams_class_period (school_id, class_id, academic_period_id),
  CONSTRAINT fk_ex_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ex_subject FOREIGN KEY (school_id, subject_id)
    REFERENCES subjects (school_id, id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_ex_period FOREIGN KEY (school_id, academic_period_id)
    REFERENCES academic_periods (school_id, id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_ex_room FOREIGN KEY (school_id, room_id)
    REFERENCES rooms (school_id, id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS exam_results (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  exam_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  score DECIMAL(8,2) NULL,
  is_absent TINYINT(1) NOT NULL DEFAULT 0,
  teacher_comment TEXT NULL,
  published TINYINT(1) NOT NULL DEFAULT 0,
  published_at TIMESTAMP NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_exam_result (school_id, exam_id, student_id),
  CONSTRAINT fk_er_exam FOREIGN KEY (school_id, exam_id)
    REFERENCES exams (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_er_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS grade_scales (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(128) NOT NULL,
  type ENUM('numeric_20','numeric_100','letter','gpa') NOT NULL,
  pass_threshold DECIMAL(8,2) NOT NULL DEFAULT 10.00,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  KEY idx_grade_scales_school (school_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS grade_scale_levels (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  scale_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  min_score DECIMAL(8,2) NOT NULL,
  max_score DECIMAL(8,2) NOT NULL,
  label VARCHAR(64) NOT NULL,
  color_hex VARCHAR(16) NULL,
  gpa_value DECIMAL(4,2) NULL,
  PRIMARY KEY (school_id, id),
  KEY idx_scale_levels_scale (school_id, scale_id),
  CONSTRAINT fk gsl_scale FOREIGN KEY (school_id, scale_id)
    REFERENCES grade_scales (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS gradebook_summary (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  class_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  academic_period_id BIGINT UNSIGNED NOT NULL,
  weighted_average DECIMAL(8,2) NOT NULL,
  rank_in_class INT UNSIGNED NULL,
  total_exams INT UNSIGNED NOT NULL DEFAULT 0,
  passed_exams INT UNSIGNED NOT NULL DEFAULT 0,
  highest_score DECIMAL(8,2) NULL,
  lowest_score DECIMAL(8,2) NULL,
  computed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_gb_student_subject_period (school_id, student_id, subject_id, academic_period_id),
  KEY idx_gb_student (school_id, student_id),
  CONSTRAINT fk_gb_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_gb_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_gb_subject FOREIGN KEY (school_id, subject_id)
    REFERENCES subjects (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_gb_period FOREIGN KEY (school_id, academic_period_id)
    REFERENCES academic_periods (school_id, id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
