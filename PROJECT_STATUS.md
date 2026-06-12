# ProfExcellent — project status

Last updated: 2026-05-09 (Phase 0 cleanup).

## Folder layout (depth 2)

```text
profexcellent/
├── README_REORGANIZED.md
├── PROJECT_STATUS.md          ← this file
├── admin_panel/               ← docs + SOURCE → app/lib/features/admin/admin_v2
├── app/                       ← Flutter + embedded PHP API
│   ├── android/
│   ├── ios/
│   ├── api/                   ← PHP REST (`ProfExcellent\`)
│   ├── assets/
│   ├── docs/
│   ├── lib/
│   ├── test/
│   ├── web/                   ← Flutter web bootstrap only (see web/README.md)
│   ├── pubspec.yaml
│   └── project.yaml
├── docs/                      ← SQL, streaming docs, API_AUDIT.md
├── realtime/live-chat-ws/     ← Node WebSocket + Redis
├── school_admin/              ← architecture notes (INTERFACES.txt)
├── web/                       ← legacy Flutter web build artefacts (non-marketing)
└── website/                   ← static marketing HTML/CSS/JS
```

### `app/lib/` target layout

```text
lib/
├── core/           ← routing, network, theme providers, guards, widgets
├── config/
├── common/         ← shared UI/utils (+ integrations such as lms_legacy_auth)
├── features/
│   ├── admin/      ← admin_v2, super_admin
│   ├── teacher/    ← prof_v2
│   ├── student/    ← etudiant_v2
│   ├── shared/     ← admissions, dashboard, classroom, fees, …
│   ├── auth/
│   ├── notifications/
│   └── parent/
├── legacy/app/     ← LMS storefront (TODO banner on each file)
├── generated/
├── locator.dart
└── main.dart
```

Dart package name: **`profexcellent`** (formerly `webinar`).

## Features by role (high level)

| Role | Mostly complete | In progress | Missing / weak |
|------|-----------------|-------------|----------------|
| **Super admin** | Platform dashboard, schools, subscriptions, revenue, plans, LMS admin UI | Finer RBAC on mixed admin URLs | Optional rename of PHP `/api/super-admin` for parity with Flutter `/admin/platform` |
| **School admin** | Centre V2 (`/admin/*`), school shell, timetable, fees, HR, inventory, classroom | Reporting polish | Consolidating duplicate teacher/school routes |
| **Teacher** | `/teacher/*` shell + `/prof/*` prof_v2 workspace | Single unified `/teacher` tree (legacy `/prof` still used) | Full web-first parity with centre data entry |
| **Student** | `/student/*` + `/etudiant/*` v2 experiences | Route consolidation (`etudiant` → `student`) | — |
| **Parent** | `/parent/*` shell | Linked-student assumptions in API | Dedicated `/api/v2/parent/*` contracts |

## Technical debt (tracked)

1. **Legacy LMS** under `lib/legacy/app/` — large surface; `common/` still imports legacy models/services until incremental extraction.
2. **Multiple video stacks** (`media_kit`, `chewie`/`video_player`, `pod_player`) — retained intentionally until LMS migration completes (see `pubspec.yaml` comment).
3. **Android/iOS bundle IDs** remain `com.webinar.webinar` for Firebase alignment; Dart rename does not change native IDs.
4. **Analyser noise** — hundreds of style / deprecation infos in legacy widgets.
5. **`/school-admin` vs `/admin`** — school operators use both namespaces; role guards now block cross-role access but UX could be simplified.

## Target architecture

- **Four URL trees** enforced post-login: `/admin/*` (centre + `/admin/platform/*` + `/admin/lms/*`), `/teacher/*` (+ legacy `/prof/*`), `/student/*` (+ `/etudiant/*`), `/parent/*`.
- **Feature modules** grouped under `features/{admin,teacher,student,shared}` with `auth`, `notifications`, `parent` alongside.
- **Legacy** isolated with migration banners; new feature code must not import `legacy/` (auth bridged via `common/integrations/lms_legacy_auth.dart`).
- **Marketing** stays in `website/`; Flutter bootstrap stays in `app/web/`.
