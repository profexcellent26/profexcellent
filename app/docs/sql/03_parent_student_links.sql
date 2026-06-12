-- Link parent users to students (RBAC: parent sees own children only)

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS parent_student_links (
  parent_user_id  BIGINT UNSIGNED NOT NULL,
  student_id      BIGINT UNSIGNED NOT NULL,
  school_id       BIGINT UNSIGNED NOT NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (parent_user_id, student_id, school_id),
  KEY idx_links_student (school_id, student_id),
  CONSTRAINT fk_psl_parent FOREIGN KEY (parent_user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_psl_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_psl_school FOREIGN KEY (school_id) REFERENCES schools(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
