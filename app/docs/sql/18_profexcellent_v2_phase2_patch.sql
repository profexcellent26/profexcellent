-- ProfExcellent v2 Phase 2 patch
-- - Add groupes.matiere_id
-- - Extend paiements status and fields used in Phase 2 controllers

SET NAMES utf8mb4;

ALTER TABLE groupes
  ADD COLUMN matiere_id BIGINT UNSIGNED NULL AFTER capacite,
  ADD CONSTRAINT fk_groupes_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE paiements
  MODIFY statut ENUM('paye', 'attente', 'partiel', 'retard') NOT NULL DEFAULT 'attente',
  ADD COLUMN mode_paiement VARCHAR(64) NULL AFTER date_paiement,
  ADD COLUMN notes TEXT NULL AFTER mode_paiement;
