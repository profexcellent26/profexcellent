-- Salaire: mensuel vs horaire (montant stocké dans enseignants.salaire selon le mode).
ALTER TABLE enseignants
  ADD COLUMN salaire_mode ENUM('mensuel', 'horaire') NOT NULL DEFAULT 'mensuel'
  AFTER salaire;
