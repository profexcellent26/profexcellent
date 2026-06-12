-- ProfExcellent v2 Phase 5 patch
-- Formations, packs, notifications, centre settings support.

SET NAMES utf8mb4;

ALTER TABLE centre
  ADD COLUMN slogan VARCHAR(255) NULL AFTER nom,
  ADD COLUMN website VARCHAR(255) NULL AFTER email,
  ADD COLUMN couleur_primaire VARCHAR(16) NULL AFTER website;

ALTER TABLE formations
  MODIFY type ENUM('live', 'video', 'presentiel', 'distance', 'domicile', 'individuel', 'groupe') NOT NULL,
  ADD COLUMN lien_live VARCHAR(512) NULL AFTER duree_heures,
  ADD COLUMN video_url VARCHAR(512) NULL AFTER lien_live,
  ADD COLUMN thumbnail_url VARCHAR(512) NULL AFTER video_url,
  ADD COLUMN date_debut DATETIME NULL AFTER thumbnail_url,
  ADD COLUMN date_fin DATETIME NULL AFTER date_debut,
  ADD COLUMN max_etudiants INT NULL AFTER date_fin,
  MODIFY statut VARCHAR(32) NOT NULL DEFAULT 'brouillon';

CREATE TABLE IF NOT EXISTS pack_formations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  pack_id BIGINT UNSIGNED NOT NULL,
  formation_id BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_pack_formation (pack_id, formation_id),
  CONSTRAINT fk_pf_pack FOREIGN KEY (pack_id) REFERENCES packs(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pf_formation FOREIGN KEY (formation_id) REFERENCES formations(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS formation_inscriptions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  formation_id BIGINT UNSIGNED NOT NULL,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_formation_etudiant (formation_id, etudiant_id),
  CONSTRAINT fk_fi_formation FOREIGN KEY (formation_id) REFERENCES formations(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_fi_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS pack_reservations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  pack_id BIGINT UNSIGNED NOT NULL,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  statut ENUM('en_attente', 'acceptee', 'refusee') NOT NULL DEFAULT 'en_attente',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_pr_pack FOREIGN KEY (pack_id) REFERENCES packs(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pr_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS centre_parametres (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  frais_inscription_defaut DECIMAL(12,2) NOT NULL DEFAULT 0,
  montant_mensuel_defaut DECIMAL(12,2) NOT NULL DEFAULT 0,
  jour_limite_paiement TINYINT UNSIGNED NOT NULL DEFAULT 5,
  envoi_rappels_auto TINYINT(1) NOT NULL DEFAULT 1,
  langue_defaut ENUM('fr', 'en', 'ar') NOT NULL DEFAULT 'fr',
  annee_scolaire_courante VARCHAR(64) NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO centre_parametres (frais_inscription_defaut, montant_mensuel_defaut, jour_limite_paiement, envoi_rappels_auto, langue_defaut, annee_scolaire_courante)
SELECT 0, 0, 5, 1, 'fr', NULL
WHERE NOT EXISTS (SELECT 1 FROM centre_parametres);
