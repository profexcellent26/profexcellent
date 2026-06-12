# Hostinger Deploy Guide — ProfExcellent

## 1) PHP API deployment

- Upload `api/` to `public_html/api/`.
- Use PHP `8.1+`.
- Required PHP extensions:
  - `pdo`
  - `openssl`
  - `mbstring`
  - `json`
  - `fileinfo`
- Run in `public_html/api/`:
  - `composer install --no-dev --optimize-autoloader`
- Configure `.env` from `api/.env.example`.
- Ensure JWT + DB variables are correctly set.

### API `.htaccess` (clean URLs + CORS)

```apache
RewriteEngine On
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^ index.php [QSA,L]

Header always set Access-Control-Allow-Origin "https://admin.profexcellent.net"
Header always set Access-Control-Allow-Origin "https://user.profexcellent.net"
Header always set Access-Control-Allow-Headers "Content-Type, Authorization, x-school-id"
Header always set Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS"
```

> If your host does not allow duplicate `Access-Control-Allow-Origin`, handle origin dynamically in PHP based on `HTTP_ORIGIN`.

## 2) Flutter web builds

### Admin panel (`admin.profexcellent.net`)

```bash
flutter build web \
  --dart-define=PROF_API_BASE=https://admin.profexcellent.net/api/ \
  --dart-define=FORCE_ADMIN=true \
  --release
```

Upload `build/web/` to the admin subdomain document root.

### User panel (`user.profexcellent.net`)

```bash
flutter build web \
  --dart-define=PROF_API_BASE=https://user.profexcellent.net/api/ \
  --release
```

Upload `build/web/` to the user subdomain document root.

## 3) Database setup

Create MySQL database and user from Hostinger panel, then run SQL files in this exact order:

1. `docs/sql/17_profexcellent_v2_school_core.sql`
2. `docs/sql/18_profexcellent_v2_phase2_patch.sql`
3. `docs/sql/19_profexcellent_v2_phase3_patch.sql`
4. `docs/sql/20_profexcellent_v2_phase5_patch.sql`
5. `docs/sql/21_profexcellent_v2_phase6_patch.sql`

Then apply seed data for Moroccan niveaux + matières.

## 4) Subdomain mapping

- `admin.profexcellent.net` -> `public_html/admin/` (Flutter web build)
- `user.profexcellent.net` -> `public_html/user/` (Flutter web build)
- `api.profexcellent.net` -> `public_html/api/` (PHP API)

## 5) Runtime verification checklist

- API health endpoint returns JSON.
- Login works for `admin`, `prof`, `etudiant`.
- `/api/v2/export/*` endpoints download files.
- TCPDF and PhpSpreadsheet classes autoload correctly.
- FCM key is valid and notifications are written to DB.
- CORS allows both admin and user domains.
