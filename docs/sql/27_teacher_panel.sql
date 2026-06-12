-- Teacher Web Panel + student/parent visibility (run on ProfExcellent MySQL)
-- Safe re-run: create tables only if not exists.

CREATE TABLE IF NOT EXISTS teacher_lessons (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id INT NOT NULL,
  enseignant_id INT NOT NULL,
  title VARCHAR(255) NOT NULL,
  description TEXT NULL,
  lesson_date DATE NULL,
  file_path VARCHAR(1024) NULL,
  mime_type VARCHAR(128) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_tl_groupe (groupe_id),
  INDEX idx_tl_ens (enseignant_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_live_sessions (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id INT NOT NULL,
  enseignant_id INT NOT NULL,
  title VARCHAR(255) NOT NULL,
  starts_at DATETIME NOT NULL,
  duration_minutes INT NOT NULL DEFAULT 60,
  status ENUM('scheduled','live','ended') NOT NULL DEFAULT 'scheduled',
  agora_channel VARCHAR(255) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_tls_groupe (groupe_id),
  INDEX idx_tls_ens (enseignant_id),
  INDEX idx_tls_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_homework (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id INT NOT NULL,
  enseignant_id INT NOT NULL,
  title VARCHAR(255) NOT NULL,
  description TEXT NULL,
  due_date DATE NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_th_groupe (groupe_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_grade_entries (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id INT NOT NULL,
  etudiant_id INT NOT NULL,
  enseignant_id INT NOT NULL,
  subject_label VARCHAR(255) NOT NULL DEFAULT '',
  exam_label VARCHAR(255) NOT NULL DEFAULT '',
  score DECIMAL(6,2) NOT NULL,
  max_score DECIMAL(6,2) NOT NULL DEFAULT 20,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_tge_etu (etudiant_id),
  INDEX idx_tge_groupe (groupe_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS teacher_attendance_marks (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id INT NOT NULL,
  etudiant_id INT NOT NULL,
  enseignant_id INT NOT NULL,
  session_date DATE NOT NULL,
  status ENUM('present','absent','late') NOT NULL DEFAULT 'present',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_att (groupe_id, etudiant_id, session_date),
  INDEX idx_tam_etu (etudiant_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS parent_etudiant_links (
  parent_user_id INT UNSIGNED NOT NULL,
  etudiant_id INT UNSIGNED NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (parent_user_id, etudiant_id),
  KEY idx_pel_child (etudiant_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
