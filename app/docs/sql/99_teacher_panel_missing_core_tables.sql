-- =============================================================================
-- ProfExcellent — core tables used by TeacherPanelController.php
-- Run in phpMyAdmin on production when centre/school tables are missing.
--
-- Tables referenced by TeacherPanelController (deduplicated):
--   enseignants, etudiants, groupes, matieres, niveaux_scolaires,
--   parent_etudiant_links, teacher_attendance_marks, teacher_conversations,
--   teacher_course_groups, teacher_course_lesson_progress, teacher_course_lessons,
--   teacher_courses, teacher_grade_entries, teacher_homework, teacher_lessons,
--   teacher_live_sessions, teacher_messages, teacher_panel_profiles,
--   teacher_registration_requests, teacher_salary_entries, users, user_fcm_tokens
--
-- You reported already having: parent_children, parent_etudiant_links, plans,
-- refresh_tokens, schools, subscriptions, teacher_* (many), users, user_fcm_tokens
-- This script creates the usual GAPS: enseignants, etudiants, groupes,
-- matieres, niveaux_scolaires, teacher_panel_profiles, teacher_registration_requests
-- plus ALTER on users if updated_at is missing (used by teacherRegistrationRequest).
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------------
-- niveaux_scolaires — referenced by groupes.niveau_id, meta endpoints, student niveau
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS niveaux_scolaires (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom_fr VARCHAR(191) NOT NULL,
  nom_ar VARCHAR(191) NULL,
  groupe ENUM('primaire', 'college', 'lycee', 'universite') NOT NULL DEFAULT 'primaire',
  ordre INT NOT NULL DEFAULT 0,
  subsection TINYINT UNSIGNED NULL DEFAULT NULL,
  KEY idx_niveaux_groupe (groupe)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- matieres — optional JOIN from groupes.matiere_id (when column exists)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS matieres (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(191) NOT NULL,
  categorie VARCHAR(64) NOT NULL DEFAULT 'autre',
  niveau_group ENUM('primaire', 'college', 'lycee', 'universite') NOT NULL DEFAULT 'college',
  KEY idx_matieres_nom (nom)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- enseignants — centre teacher profile; TeacherPanel uses id as "enseignant_id"
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS enseignants (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  specialite VARCHAR(191) NULL,
  salaire DECIMAL(12,2) NOT NULL DEFAULT 0,
  contrat_type VARCHAR(64) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_enseignants_user (user_id),
  KEY idx_enseignants_user (user_id),
  CONSTRAINT fk_enseignants_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- groupes — teacher-owned classes; heavily joined across the panel
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS groupes (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(120) NOT NULL,
  niveau_id BIGINT UNSIGNED NOT NULL,
  enseignant_id BIGINT UNSIGNED NULL,
  type_cours ENUM('presentiel', 'distance', 'domicile', 'individuel', 'groupe') NOT NULL DEFAULT 'groupe',
  capacite INT NOT NULL DEFAULT 0,
  matiere_id BIGINT UNSIGNED NULL,
  date_debut DATE NULL,
  date_fin DATE NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_groupes_niveau FOREIGN KEY (niveau_id) REFERENCES niveaux_scolaires(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_groupes_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_groupes_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- etudiants — students linked to users + a groupe
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS etudiants (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  numero_etudiant VARCHAR(64) NOT NULL,
  nom_parent VARCHAR(255) NOT NULL DEFAULT '',
  telephone VARCHAR(64) NOT NULL DEFAULT '',
  niveau_scolaire VARCHAR(191) NOT NULL DEFAULT '—',
  date_inscription DATE NOT NULL,
  frais_inscription DECIMAL(12,2) NOT NULL DEFAULT 0,
  montant_mensuel DECIMAL(12,2) NOT NULL DEFAULT 0,
  type_cours ENUM('presentiel', 'distance', 'domicile', 'individuel', 'groupe', 'live') NOT NULL DEFAULT 'presentiel',
  groupe_id BIGINT UNSIGNED NULL,
  pack_id BIGINT UNSIGNED NULL,
  status ENUM('actif', 'parti') NOT NULL DEFAULT 'actif',
  date_depart DATE NULL,
  motif_depart TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_etudiants_numero (numero_etudiant),
  KEY idx_etudiants_groupe (groupe_id),
  KEY idx_etudiants_user (user_id),
  CONSTRAINT fk_etudiants_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_etudiants_groupe FOREIGN KEY (groupe_id) REFERENCES groupes(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- teacher_panel_profiles — extended teacher registration / profile fields
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_panel_profiles (
  enseignant_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
  niveau_label VARCHAR(191) NULL,
  matiere_label VARCHAR(191) NULL,
  adresse VARCHAR(255) NULL,
  ville VARCHAR(120) NULL,
  photo_url VARCHAR(512) NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_tpp_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- teacher_registration_requests — adminTeacherRequestsIndex()
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_registration_requests (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  status VARCHAR(32) NOT NULL DEFAULT 'pending',
  payload JSON NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_trr_user (user_id),
  CONSTRAINT fk_trr_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------------
-- Optional: users.updated_at — UPDATE in teacherRegistrationRequest()
-- Run only if: SHOW COLUMNS FROM users LIKE 'updated_at'; returns empty.
-- ---------------------------------------------------------------------------
-- ALTER TABLE users ADD COLUMN updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP;

-- ---------------------------------------------------------------------------
-- Optional seed: first niveau + matière when tables are empty (safe re-run)
-- ---------------------------------------------------------------------------
INSERT INTO niveaux_scolaires (nom_fr, groupe, ordre)
SELECT 'Non spécifié', 'primaire', 0
FROM (SELECT 1 AS _) x
WHERE NOT EXISTS (SELECT 1 FROM niveaux_scolaires LIMIT 1);

INSERT INTO matieres (nom, categorie, niveau_group)
SELECT 'Général', 'autre', 'college'
FROM (SELECT 1 AS _) y
WHERE NOT EXISTS (SELECT 1 FROM matieres LIMIT 1);
