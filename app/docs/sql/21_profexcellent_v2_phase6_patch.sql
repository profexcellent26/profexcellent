-- ProfExcellent v2 Phase 6 patch
SET NAMES utf8mb4;

ALTER TABLE etudiants
  MODIFY motif_depart ENUM('fin_scolarite','demenagement','insatisfaction','financier','autre') NULL,
  ADD COLUMN IF NOT EXISTS solde_final DECIMAL(10,2) NOT NULL DEFAULT 0 AFTER motif_depart,
  MODIFY date_depart DATE NULL;

CREATE TABLE IF NOT EXISTS rappels_log (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type ENUM('paiement','absence') NOT NULL,
  destinataires_count INT NOT NULL DEFAULT 0,
  envoyes_count INT NOT NULL DEFAULT 0,
  erreurs_count INT NOT NULL DEFAULT 0,
  envoye_par BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_rappels_created_at (created_at),
  CONSTRAINT fk_rappels_user FOREIGN KEY (envoye_par) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS export_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type VARCHAR(64) NOT NULL,
  filtres_json JSON NULL,
  genere_par BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_export_created_at (created_at),
  CONSTRAINT fk_exports_user FOREIGN KEY (genere_par) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
