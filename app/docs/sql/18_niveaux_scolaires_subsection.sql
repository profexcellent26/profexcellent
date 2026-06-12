-- Adds [subsection] for lycée grouping in UI (tronc / 1ère bac / 2ème bac).
-- Run once on existing DBs created before niveaux_scolaires.subsection existed.

SET @col := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'niveaux_scolaires'
    AND COLUMN_NAME = 'subsection'
);
SET @sql := IF(
  @col = 0,
  'ALTER TABLE niveaux_scolaires ADD COLUMN subsection TINYINT UNSIGNED NULL DEFAULT NULL COMMENT ''Lycée: 1=tronc, 2=1ère bac, 3=2ème bac'' AFTER ordre',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Inserts new Moroccan programme labels when missing (same logic as 17_profexcellent_v2_school_core.sql).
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
