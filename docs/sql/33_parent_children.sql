-- Parent ↔ élève links (centre Morocco schema). Run after etudiants exists.
-- Complements legacy parent_etudiant_links from docs/sql/27_teacher_panel.sql

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS parent_children (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  parent_user_id BIGINT UNSIGNED NOT NULL,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  relationship ENUM('father','mother','guardian') NOT NULL DEFAULT 'guardian',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY unique_parent_child (parent_user_id, etudiant_id),
  KEY idx_pc_parent (parent_user_id),
  KEY idx_pc_child (etudiant_id),
  CONSTRAINT fk_pc_parent_user FOREIGN KEY (parent_user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_pc_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- v2 auth registration uses role `parent`
ALTER TABLE users MODIFY COLUMN role ENUM('admin','prof','etudiant','parent') NOT NULL;
