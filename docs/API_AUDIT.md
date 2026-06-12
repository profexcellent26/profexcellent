# ProfExcellent API audit (`app/api/`)

Generated during the Phase 0 cleanup (2026-05). Routes are registered in `app/api/src/Core/App.php` unless noted.

## Summary

| Area | Base path | Primary consumers |
|------|-----------|-------------------|
| Legacy auth | `/api/auth/*`, `/api/v2/auth/*` | LMS legacy + optional v2 clients |
| School / SaaS | `/api/students`, `/api/classes`, `/api/school/*`, `/api/subscription/*` | Flutter school-admin modules |
| Platform super-admin | `/api/super-admin/*` | Flutter `SuperAdminRepository` (`api/super-admin/`) |
| Centre & portals (v2) | `/api/v2/*` | Flutter `ProfSchoolApiClient` / admin_v2 / prof_v2 / etudiant_v2 |
| Live / HLS | `/api/live/*`, `/api/v2/live-courses/*` | Live player, WebSocket gate, recordings |

## Flutter usage (representative)

- **Super-admin dashboard & LMS tools** call `api/super-admin/...` via `features/admin/super_admin/data/repositories/super_admin_repository.dart`.
- **Centre admin, teacher prof portal, student v2** call `api/v2/...` via `core/network/prof_school_api_client.dart` and feature repositories under `features/admin/admin_v2`, `features/teacher/prof_v2`, `features/student/etudiant_v2`, and shared modules.
- **Legacy LMS storefront** still hits historic Laravel-style paths through `Constants.baseUrl` in `legacy/` services (not exhaustively mapped here).

## Route inventory (PHP)

### Auth

- `POST /api/auth/login`, `register`, `refresh`, `forgot-password`, `verify-otp`, `social/{provider}`
- `POST /api/v2/auth/login`, `register`, `refresh`

### Super-admin (JWT + `super_admin`)

- `GET /api/super-admin/dashboard`
- `GET /api/super-admin/schools`, `GET /api/super-admin/schools/{id}`
- `PUT /api/super-admin/schools/{id}/status`, `PUT .../plan`
- `GET /api/super-admin/subscriptions`, `PUT .../{id}`, `POST .../manual`
- `GET /api/super-admin/revenue`
- `GET|POST /api/super-admin/plans`, `PUT|DELETE .../{id}`

### School operator (JWT; roles vary)

- `GET|POST /api/students`, `POST .../bulk-import`, `GET|PUT|DELETE /api/students/{id}`, uploads & PDFs
- `GET|POST /api/classes`
- `GET|PUT /api/school/info`
- `GET /api/subscription/current`, `plans`, `POST upgrade`, `GET invoices`

### API v2 (centre + teacher + student)

High-volume groups (non-exhaustive; see `App.php` for full list):

- Référentiel: `/api/v2/niveaux`, `/api/v2/matieres`
- Étudiants / enseignants / groupes / paiements / séances / présences / dépenses / rapports / stats
- Portails: `/api/v2/prof/*`, `/api/v2/etudiant/*`
- Formations & packs & notifications & centre settings
- Exports PDF/Excel under `/api/v2/export/...`
- Rappels `/api/v2/rappels/...`

### Live streaming & recordings

- `GET /api/live/verify-stream` (WS gate)
- Viewers: `POST /api/live/join`, `ping`, `leave`, `GET viewers-count`, `GET cleanup-viewers`
- Recording: `POST start-recording`, `stop-recording`, `GET replays`, `GET replay/{id}`, `GET verify-recording`
- Courses: `/api/v2/live-courses` CRUD + enroll/start/end/attendance + signed playback

## Orphan / low-visibility endpoints

- **Criteria**: no `grep` hit in `app/lib` for the path segment (manual sampling).
- Examples likely consumed only by scripts, workers, or external tools:  
  `POST /api/internal/live/maintenance`, `GET /api/v2/live-courses/auto-update`, `GET /api/live/cleanup-viewers`.

*(Re-run a repo-wide search when adding new clients.)*

## Gaps vs target roles

| Role | Gap |
|------|-----|
| **Teacher web** | Many flows use generic `role:admin` or `role:prof` on v2; dedicated parent-safe DTOs and teacher-only listings are incomplete for some resources. |
| **Student app** | Strong coverage under `/api/v2/etudiant/*` + live courses; school-wide modules (`/api/students`) are irrelevant — OK. |
| **Parent app** | No dedicated `/api/v2/parent/*` namespace in `App.php`; parent UI likely reuses student/fee endpoints via linked student id — **needs explicit API design**. |

## Notes

- Flutter **route** prefixes (`/admin/platform`, `/admin/lms`) are unrelated to PHP path naming; PHP super-admin remains `/api/super-admin/*`.
