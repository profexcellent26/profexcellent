-- Ajoute le type de cours et le montant mensuel sur les étudiants (aligné formulaire admin).
SET NAMES utf8mb4;

ALTER TABLE etudiants
  ADD COLUMN montant_mensuel DECIMAL(12,2) NOT NULL DEFAULT 0 AFTER frais_inscription,
  ADD COLUMN type_cours ENUM(
    'presentiel',
    'distance',
    'domicile',
    'individuel',
    'groupe',
    'live'
  ) NOT NULL DEFAULT 'presentiel' AFTER montant_mensuel;
