-- Matières supplémentaires (même logique que le second bloc INSERT dans 17_profexcellent_v2_school_core.sql).
-- À exécuter sur une base déjà déployée si ce fichier n’a pas encore été appliqué.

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
