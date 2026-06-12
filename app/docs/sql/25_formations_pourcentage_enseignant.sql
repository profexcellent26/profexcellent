-- Optional: pourcentage versé à l'enseignant (écran Cours centre admin).
-- Déjà appliqué automatiquement au premier appel API via FormationController::ensureFormationExtras.
ALTER TABLE formations
  ADD COLUMN pourcentage_enseignant DECIMAL(6,2) NULL DEFAULT NULL;
