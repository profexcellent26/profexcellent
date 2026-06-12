-- Abonnements par étudiant (frais / pack), taxe, remise — centre scolaire.
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS abonnements_scolaires (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  pack_id BIGINT UNSIGNED NOT NULL,
  annee_academique VARCHAR(32) NOT NULL,
  tarification ENUM('mensuel','annuel','trimestriel') NOT NULL DEFAULT 'mensuel',
  statut ENUM('actif','suspendu','expire','brouillon') NOT NULL DEFAULT 'brouillon',
  taxe_est_pourcent TINYINT(1) NOT NULL DEFAULT 1,
  taxe_valeur DECIMAL(12,4) NOT NULL DEFAULT 0,
  remise_est_pourcent TINYINT(1) NOT NULL DEFAULT 1,
  remise_valeur DECIMAL(12,4) NOT NULL DEFAULT 0,
  sous_total DECIMAL(12,2) NOT NULL DEFAULT 0,
  montant_taxe DECIMAL(12,2) NOT NULL DEFAULT 0,
  montant_remise DECIMAL(12,2) NOT NULL DEFAULT 0,
  total DECIMAL(12,2) NOT NULL DEFAULT 0,
  remarque TEXT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_abos_etu FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_abos_pack FOREIGN KEY (pack_id) REFERENCES packs(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  KEY idx_abos_deleted (deleted_at),
  KEY idx_abos_statut (statut)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
