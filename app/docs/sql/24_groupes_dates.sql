-- Période du groupe (affichée sur le formulaire admin).
ALTER TABLE groupes
  ADD COLUMN date_debut DATE NULL AFTER matiere_id,
  ADD COLUMN date_fin DATE NULL AFTER date_debut;
