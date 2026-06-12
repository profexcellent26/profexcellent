-- Student homework submissions (ProfExcellent MySQL)
-- Run after docs/sql/27_teacher_panel.sql (teacher_homework).

CREATE TABLE IF NOT EXISTS teacher_homework_submissions (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  homework_id INT UNSIGNED NOT NULL,
  etudiant_id INT UNSIGNED NOT NULL,
  text_answer TEXT,
  file_path VARCHAR(500),
  file_name VARCHAR(255),
  submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  teacher_feedback TEXT,
  grade DECIMAL(4,2),
  UNIQUE KEY unique_submission (homework_id, etudiant_id),
  INDEX idx_ths_etu (etudiant_id),
  CONSTRAINT fk_ths_homework FOREIGN KEY (homework_id) REFERENCES teacher_homework(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
