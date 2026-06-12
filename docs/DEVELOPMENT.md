# ProfExcellent — développement

## Lancer l’administration (centre)

L’interface d’administration unique est **`/admin/dashboard`** (administration centre V2). Aucun `--dart-define=FORCE_ADMIN` n’est nécessaire par défaut (`AppConfig.forceCentreAdminV2` est activé par défaut).

```bash
cd app
flutter run -d chrome --web-port=8096
```

**URL :** [http://localhost:8096/#/admin/dashboard](http://localhost:8096/#/admin/dashboard)

Les anciennes URL **`/super-admin`** sont réécrites vers **`/admin/platform/*`** (et **`/super-admin/lms/*`** vers **`/admin/lms/*`**). Avec `AppConfig.forceCentreAdminV2` (défaut), **`/admin/platform`** et **`/admin/platform/dashboard`** redirigent vers **`/admin/dashboard`** (accueil centre). Les écrans LMS (catégories, chapitres, quiz, coupons, etc.) vivent sous **`/admin/lms/*`**.
