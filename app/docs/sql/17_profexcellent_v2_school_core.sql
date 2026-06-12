-- ProfExcellent v2 - School core schema (MySQL 8+)
-- Covers: centre, users (admin/prof/etudiant), students, teachers, subjects,
-- timetable, attendance, payments, expenses, reports, packs, formations, notifications.

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE IF NOT EXISTS centre (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,
  logo VARCHAR(512) NULL,
  adresse VARCHAR(255) NULL,
  tel VARCHAR(64) NULL,
  email VARCHAR(255) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(120) NOT NULL,
  prenom VARCHAR(120) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  role ENUM('admin', 'prof', 'etudiant') NOT NULL,
  telephone VARCHAR(64) NULL,
  photo VARCHAR(512) NULL,
  status ENUM('active', 'inactive') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS niveaux_scolaires (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom_fr VARCHAR(191) NOT NULL,
  nom_ar VARCHAR(191) NULL,
  groupe ENUM('primaire', 'college', 'lycee', 'universite') NOT NULL,
  ordre INT NOT NULL,
  subsection TINYINT UNSIGNED NULL DEFAULT NULL COMMENT 'Lycée: 1=tronc, 2=1ère bac, 3=2ème bac'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS matieres (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(191) NOT NULL,
  categorie ENUM('litteraire', 'sciences', 'economie', 'technique', 'electronique', 'autre') NOT NULL,
  niveau_group ENUM('primaire', 'college', 'lycee', 'universite') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS enseignants (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  specialite VARCHAR(191) NULL,
  salaire DECIMAL(12,2) NOT NULL DEFAULT 0,
  contrat_type VARCHAR(64) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_enseignants_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS packs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(191) NOT NULL,
  niveau_group ENUM('primaire', 'college', 'lycee', 'universite') NOT NULL,
  categorie VARCHAR(64) NOT NULL,
  prix DECIMAL(12,2) NOT NULL,
  description TEXT NULL,
  duree_heures INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS groupes (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(120) NOT NULL,
  niveau_id BIGINT UNSIGNED NOT NULL,
  enseignant_id BIGINT UNSIGNED NULL,
  type_cours ENUM('presentiel', 'distance', 'domicile', 'individuel', 'groupe') NOT NULL DEFAULT 'groupe',
  capacite INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_groupes_niveau FOREIGN KEY (niveau_id) REFERENCES niveaux_scolaires(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_groupes_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS etudiants (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  numero_etudiant VARCHAR(64) NOT NULL UNIQUE,
  nom_parent VARCHAR(255) NOT NULL,
  telephone VARCHAR(64) NOT NULL,
  niveau_scolaire VARCHAR(191) NOT NULL,
  date_inscription DATE NOT NULL,
  frais_inscription DECIMAL(12,2) NOT NULL DEFAULT 0,
  groupe_id BIGINT UNSIGNED NULL,
  pack_id BIGINT UNSIGNED NULL,
  status ENUM('actif', 'parti') NOT NULL DEFAULT 'actif',
  date_depart DATE NULL,
  motif_depart TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_etudiants_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_etudiants_groupe FOREIGN KEY (groupe_id) REFERENCES groupes(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_etudiants_pack FOREIGN KEY (pack_id) REFERENCES packs(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS etudiant_matieres (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  matiere_id BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_etudiant_matiere (etudiant_id, matiere_id),
  CONSTRAINT fk_em_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_em_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS enseignant_matieres (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  enseignant_id BIGINT UNSIGNED NOT NULL,
  matiere_id BIGINT UNSIGNED NOT NULL,
  niveau_id BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_ens_mat_niv (enseignant_id, matiere_id, niveau_id),
  CONSTRAINT fk_ensm_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ensm_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ensm_niveau FOREIGN KEY (niveau_id) REFERENCES niveaux_scolaires(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS seances (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  groupe_id BIGINT UNSIGNED NOT NULL,
  enseignant_id BIGINT UNSIGNED NOT NULL,
  matiere_id BIGINT UNSIGNED NOT NULL,
  date DATE NOT NULL,
  heure_debut TIME NOT NULL,
  heure_fin TIME NOT NULL,
  type ENUM('live', 'presentiel', 'distance', 'domicile', 'individuel', 'groupe') NOT NULL,
  lieu_ou_lien VARCHAR(255) NULL,
  statut ENUM('programmee', 'effectuee', 'annulee') NOT NULL DEFAULT 'programmee',
  satisfait TINYINT(1) NOT NULL DEFAULT 0,
  payee TINYINT(1) NOT NULL DEFAULT 0,
  validee TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_seance_groupe FOREIGN KEY (groupe_id) REFERENCES groupes(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_seance_ens FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_seance_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS presences (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  seance_id BIGINT UNSIGNED NOT NULL,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  statut ENUM('present', 'absent', 'retard') NOT NULL,
  marked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_presence_unique (seance_id, etudiant_id),
  CONSTRAINT fk_presence_seance FOREIGN KEY (seance_id) REFERENCES seances(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_presence_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS paiements (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  mois TINYINT UNSIGNED NOT NULL,
  annee SMALLINT UNSIGNED NOT NULL,
  montant_du DECIMAL(12,2) NOT NULL DEFAULT 0,
  montant_paye DECIMAL(12,2) NOT NULL DEFAULT 0,
  date_paiement DATE NULL,
  statut ENUM('paye', 'attente', 'retard') NOT NULL DEFAULT 'attente',
  recu_number VARCHAR(64) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_paiement_period (etudiant_id, mois, annee),
  CONSTRAINT fk_paiements_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS depenses (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  categorie ENUM('loyer', 'salaires', 'materiel', 'electricite', 'autre') NOT NULL,
  montant DECIMAL(12,2) NOT NULL,
  date DATE NOT NULL,
  description TEXT NULL,
  recu_url VARCHAR(512) NULL,
  created_by BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_depenses_user FOREIGN KEY (created_by) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS rapports (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  etudiant_id BIGINT UNSIGNED NOT NULL,
  enseignant_id BIGINT UNSIGNED NOT NULL,
  periode VARCHAR(64) NOT NULL,
  contenu_markdown LONGTEXT NOT NULL,
  pdf_url VARCHAR(512) NULL,
  envoye TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rapports_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_rapports_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS formations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  titre VARCHAR(255) NOT NULL,
  description TEXT NULL,
  type ENUM('live', 'video', 'presentiel') NOT NULL,
  enseignant_id BIGINT UNSIGNED NULL,
  matiere_id BIGINT UNSIGNED NULL,
  niveau_id BIGINT UNSIGNED NULL,
  pack_id BIGINT UNSIGNED NULL,
  prix DECIMAL(12,2) NOT NULL DEFAULT 0,
  statut VARCHAR(32) NOT NULL DEFAULT 'draft',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_formations_enseignant FOREIGN KEY (enseignant_id) REFERENCES enseignants(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_formations_matiere FOREIGN KEY (matiere_id) REFERENCES matieres(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_formations_niveau FOREIGN KEY (niveau_id) REFERENCES niveaux_scolaires(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_formations_pack FOREIGN KEY (pack_id) REFERENCES packs(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  titre VARCHAR(255) NOT NULL,
  corps TEXT NOT NULL,
  type VARCHAR(64) NULL,
  lu TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO niveaux_scolaires (nom_fr, nom_ar, groupe, ordre, subsection)
SELECT * FROM (
  SELECT '1ère année primaire', 'السنة الأولى ابتدائي', 'primaire', 1, NULL UNION ALL
  SELECT '2ème année primaire', 'السنة الثانية ابتدائي', 'primaire', 2, NULL UNION ALL
  SELECT '3ème année primaire', 'السنة الثالثة ابتدائي', 'primaire', 3, NULL UNION ALL
  SELECT '4ème année primaire', 'السنة الرابعة ابتدائي', 'primaire', 4, NULL UNION ALL
  SELECT '5ème année primaire', 'السنة الخامسة ابتدائي', 'primaire', 5, NULL UNION ALL
  SELECT '6ème année primaire', 'السنة السادسة ابتدائي', 'primaire', 6, NULL UNION ALL
  SELECT '1ère année collège', 'السنة الأولى إعدادي', 'college', 1, NULL UNION ALL
  SELECT '2ème année collège', 'السنة الثانية إعدادي', 'college', 2, NULL UNION ALL
  SELECT '3ème année collège', 'السنة الثالثة إعدادي', 'college', 3, NULL UNION ALL
  SELECT 'Tronc commun sciences', 'الجذع المشترك علوم', 'lycee', 1, 1 UNION ALL
  SELECT 'Tronc commun lettres', 'الجذع المشترك آداب', 'lycee', 2, 1 UNION ALL
  SELECT '1ère année bac lettres', 'الأولى بكالوريا آداب', 'lycee', 3, 2 UNION ALL
  SELECT '1ère année bac sciences expérimentales', 'الأولى بكالوريا علوم تجريبية', 'lycee', 4, 2 UNION ALL
  SELECT '1ère année bac sciences mathématiques', 'الأولى بكالوريا علوم رياضية', 'lycee', 5, 2 UNION ALL
  SELECT '1ère année bac sciences économiques', 'الأولى بكالوريا علوم اقتصادية', 'lycee', 6, 2 UNION ALL
  SELECT '2ème année bac sciences physiques (PC)', 'الثانية بكالوريا علوم فيزيائية', 'lycee', 7, 3 UNION ALL
  SELECT '2ème année bac sciences de la vie et de la terre (SVT)', 'الثانية بكالوريا علوم الحياة والأرض', 'lycee', 8, 3 UNION ALL
  SELECT '2ème année bac sciences mathématiques', 'الثانية بكالوريا علوم رياضية', 'lycee', 9, 3 UNION ALL
  SELECT '2ème année bac sciences économiques et gestion', 'الثانية بكالوريا علوم اقتصادية وتدبير', 'lycee', 10, 3 UNION ALL
  SELECT '2ème année bac sciences et technologies', 'الثانية بكالوريا علوم وتكنولوجيات', 'lycee', 11, 3 UNION ALL
  SELECT '2ème année bac arts appliqués', 'الثانية بكالوريا فنون تطبيقية', 'lycee', 12, 3 UNION ALL
  SELECT '2ème année bac lettres et sciences humaines', 'الثانية بكالوريا آداب وعلوم إنسانية', 'lycee', 13, 3 UNION ALL
  SELECT '2ème année bac enseignement originel', 'الثانية بكالوريا التعليم الأصيل', 'lycee', 14, 3 UNION ALL
  SELECT 'Enseignement supérieur universitaire', 'التعليم الجامعي', 'universite', 1, NULL
) AS seed
WHERE NOT EXISTS (
  SELECT 1 FROM niveaux_scolaires n
  WHERE n.nom_fr = seed.nom_fr
);

INSERT INTO matieres (nom, categorie, niveau_group)
SELECT * FROM (
  SELECT 'Mathématiques', 'sciences', 'primaire' UNION ALL
  SELECT 'Physique et Chimie', 'sciences', 'college' UNION ALL
  SELECT 'Sciences de la Vie et de la Terre (SVT)', 'sciences', 'college' UNION ALL
  SELECT 'Économie et Gestion', 'economie', 'lycee' UNION ALL
  SELECT 'Sciences Sociales (اجتماعيات)', 'litteraire', 'college' UNION ALL
  SELECT 'Philosophie', 'litteraire', 'lycee' UNION ALL
  SELECT 'Éducation Islamique', 'litteraire', 'primaire' UNION ALL
  SELECT 'Langue Française', 'litteraire', 'primaire' UNION ALL
  SELECT 'Langue Anglaise', 'litteraire', 'college' UNION ALL
  SELECT 'Langue Arabe', 'litteraire', 'primaire' UNION ALL
  SELECT 'Autre Matière', 'autre', 'universite'
) AS m
WHERE NOT EXISTS (
  SELECT 1 FROM matieres x
  WHERE x.nom = m.nom AND x.niveau_group = m.niveau_group
);

-- Matières supplémentaires (libellés demandés) — une ligne par (nom, niveau_group) pour le filtre par cycle.
INSERT INTO matieres (nom, categorie, niveau_group)
SELECT * FROM (
  SELECT 'Math', 'sciences', 'primaire' UNION ALL
  SELECT 'Math', 'sciences', 'college' UNION ALL
  SELECT 'Math', 'sciences', 'lycee' UNION ALL
  SELECT 'Physique & Chimie', 'sciences', 'college' UNION ALL
  SELECT 'Physique & Chimie', 'sciences', 'lycee' UNION ALL
  SELECT 'SVT', 'sciences', 'college' UNION ALL
  SELECT 'SVT', 'sciences', 'lycee' UNION ALL
  SELECT 'Économie', 'economie', 'college' UNION ALL
  SELECT 'Économie', 'economie', 'lycee' UNION ALL
  SELECT 'Langue Anglais', 'litteraire', 'primaire' UNION ALL
  SELECT 'Langue Anglais', 'litteraire', 'college' UNION ALL
  SELECT 'Langue Anglais', 'litteraire', 'lycee' UNION ALL
  SELECT 'Langue Français', 'litteraire', 'primaire' UNION ALL
  SELECT 'Langue Français', 'litteraire', 'college' UNION ALL
  SELECT 'Langue Français', 'litteraire', 'lycee' UNION ALL
  SELECT 'اللغة العربية', 'litteraire', 'primaire' UNION ALL
  SELECT 'اللغة العربية', 'litteraire', 'college' UNION ALL
  SELECT 'اللغة العربية', 'litteraire', 'lycee' UNION ALL
  SELECT 'الإجتماعيات', 'litteraire', 'college' UNION ALL
  SELECT 'الإجتماعيات', 'litteraire', 'lycee' UNION ALL
  SELECT 'التربية الإسلامية', 'litteraire', 'primaire' UNION ALL
  SELECT 'التربية الإسلامية', 'litteraire', 'college' UNION ALL
  SELECT 'التربية الإسلامية', 'litteraire', 'lycee' UNION ALL
  SELECT 'الفلسفة', 'litteraire', 'lycee'
) AS m
WHERE NOT EXISTS (
  SELECT 1 FROM matieres x
  WHERE x.nom = m.nom AND x.niveau_group = m.niveau_group
);

SET FOREIGN_KEY_CHECKS = 1;
