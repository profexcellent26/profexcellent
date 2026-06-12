-- Extended fields for teacher web panel profile (1:1 with enseignants.id).
CREATE TABLE IF NOT EXISTS teacher_panel_profiles (
  enseignant_id INT UNSIGNED PRIMARY KEY,
  niveau_label VARCHAR(128) NULL,
  matiere_label VARCHAR(128) NULL,
  adresse VARCHAR(255) NULL,
  ville VARCHAR(128) NULL,
  photo_url VARCHAR(1024) NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
