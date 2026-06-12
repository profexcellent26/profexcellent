-- ProfExcellent v2 Phase 3 patch
-- Extend depenses categories to include internet.

SET NAMES utf8mb4;

ALTER TABLE depenses
  MODIFY categorie ENUM('loyer', 'salaires', 'materiel', 'electricite', 'internet', 'autre') NOT NULL;
