-- Paie enseignants (bulletins mensuels) — exécuter sur la base du centre après déploiement API.
CREATE TABLE IF NOT EXISTS paies_enseignants (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  enseignant_id BIGINT UNSIGNED NOT NULL,
  mois TINYINT UNSIGNED NOT NULL,
  annee SMALLINT UNSIGNED NOT NULL,
  heures DECIMAL(10,2) NOT NULL DEFAULT 0,
  salaire_brut DECIMAL(12,2) NOT NULL DEFAULT 0,
  deductions DECIMAL(12,2) NOT NULL DEFAULT 0,
  salaire_net DECIMAL(12,2) NOT NULL DEFAULT 0,
  statut ENUM('attente','approuve','refuse') NOT NULL DEFAULT 'attente',
  notes TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_paie_enseignant_periode (enseignant_id, mois, annee),
  CONSTRAINT fk_paies_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
