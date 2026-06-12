-- Teacher salary lines (centre admin enters; teacher views).
CREATE TABLE IF NOT EXISTS teacher_salary_entries (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  teacher_id INT UNSIGNED NOT NULL COMMENT 'enseignants.id',
  student_id INT UNSIGNED NOT NULL DEFAULT 0,
  student_name VARCHAR(255) NOT NULL,
  prix_brut DECIMAL(10,2) NOT NULL,
  nombre_sessions INT DEFAULT 1,
  benefice_prof DECIMAL(10,2) NOT NULL,
  benefice_plateforme DECIMAL(10,2) NOT NULL,
  mois VARCHAR(7) NOT NULL,
  statut ENUM('pending','paid') NOT NULL DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_tse_teacher (teacher_id),
  INDEX idx_tse_mois (mois)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
