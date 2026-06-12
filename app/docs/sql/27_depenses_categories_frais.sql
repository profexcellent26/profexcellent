-- Catégories « frais employés / enseignants » + migration des anciennes valeurs.
SET NAMES utf8mb4;

ALTER TABLE depenses
  MODIFY categorie ENUM(
    'loyer', 'salaires', 'materiel', 'electricite', 'internet', 'autre',
    'frais_employes', 'frais_enseignants'
  ) NOT NULL;

UPDATE depenses SET categorie = 'frais_employes' WHERE categorie = 'salaires';
UPDATE depenses SET categorie = 'autre' WHERE categorie = 'materiel';
