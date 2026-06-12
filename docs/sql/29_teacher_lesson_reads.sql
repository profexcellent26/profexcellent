-- Student read receipts for teacher-published lessons (ProfExcellent MySQL)

CREATE TABLE IF NOT EXISTS teacher_lesson_reads (
  etudiant_id INT UNSIGNED NOT NULL,
  lesson_id INT UNSIGNED NOT NULL,
  read_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (etudiant_id, lesson_id),
  KEY idx_tlr_lesson (lesson_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
