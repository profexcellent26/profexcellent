-- Idempotent seed: niveaux scolaires (Maroc) + matières de base.
-- Exécuté aussi via POST /api/v2/niveaux/seed-morocco (admin).
SET NAMES utf8mb4;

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
