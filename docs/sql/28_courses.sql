-- Teacher Web Panel — Courses (curriculum) tables.
-- A course is a teacher-curated container holding ordered lessons; courses are
-- assigned to one or more groups, and per-group completion is tracked.
-- Run AFTER docs/sql/27_teacher_panel.sql.

CREATE TABLE IF NOT EXISTS teacher_courses (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  enseignant_id INT NOT NULL,
  titre VARCHAR(255) NOT NULL,
  matiere VARCHAR(128) NOT NULL DEFAULT '',
  description TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_tc_ens (enseignant_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_course_groups (
  course_id INT UNSIGNED NOT NULL,
  groupe_id INT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (course_id, groupe_id),
  KEY idx_tcg_groupe (groupe_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_course_lessons (
  course_id INT UNSIGNED NOT NULL,
  lesson_id INT UNSIGNED NOT NULL,
  position INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (course_id, lesson_id),
  KEY idx_tcl_position (course_id, position),
  KEY idx_tcl_lesson (lesson_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_course_lesson_progress (
  course_id INT UNSIGNED NOT NULL,
  lesson_id INT UNSIGNED NOT NULL,
  groupe_id INT NOT NULL,
  completed_at DATETIME NULL,
  PRIMARY KEY (course_id, lesson_id, groupe_id),
  KEY idx_tclp_completed (course_id, completed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
