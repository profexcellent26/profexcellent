# Panneau d’administration ProfExcellent

## Où est le code source ?

Le code du panneau admin **doit rester compilé dans le package Flutter principal** (`app`, nom de package Dart **`profexcellent`**), car il importe massivement :

- `package:profexcellent/core/...`
- `package:profexcellent/features/shared/timetable/...`
- `package:profexcellent/locator.dart`
- etc.

Les fichiers Dart **ne peuvent pas** vivre uniquement dans ce dossier sans être un **package Dart séparé** avec dépendances correctes (sinon dépendance circulaire : `app` → `admin_panel` → `app`).

**Emplacement canonique des sources (celui utilisé par le compilateur et l’IDE) :**

```text
app/lib/features/admin/admin_v2/
```

## Navigation depuis ce dossier

Un lien symbolique **`SOURCE`** pointe vers ce répertoire pour que vous puissiez ouvrir tout le panneau admin depuis `profexcellent/admin_panel/` dans le Finder ou l’explorateur de fichiers.

## Fichiers qui structurent le panneau

| Rôle | Chemin |
|------|--------|
| Coque (menu latéral, layout) | `app/lib/features/admin/admin_v2/shell/admin_shell_screen.dart` |
| Branchement si URL `/admin/…` | `app/lib/features/shared/dashboard/prof_workspace_scaffold.dart` |
| Routes `/admin/…` | `app/lib/core/router/app_router.dart` |
| Tableau de bord admin | `app/lib/features/admin/admin_v2/dashboard/admin_dashboard_screen.dart` |

## Pour un vrai découpage `profexcellent/admin_panel` en package

1. Extraire un package partagé (ex. `profexcellent_core`) : client API, thème commun, modèles.
2. Créer le package `admin_panel` qui ne dépend **que** de ce noyau.
3. Faire dépendre `app` de `admin_panel` et retirer `admin_v2` de `app/lib/features/`.

---

*Ce dossier ne contient pas de second jeu de sources : il documente l’emplacement réel et fournit un lien `SOURCE` vers les fichiers.*
