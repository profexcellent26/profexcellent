# profexcellent_teacher — Teacher Web Panel

Standalone Flutter **web** app for centre teachers (`prof` JWT role). It talks to the same PHP API as the main mobile app (`app/api/`).

## Layout

- `lib/core/` — `theme/`, `constants/`, `widgets/`, `services/api_client.dart`
- `lib/config/` — `router.dart` (go_router + auth guard), `di.dart` (get_it), `environment.dart` (`assets/.env` via flutter_dotenv + `--dart-define`)
- `lib/features/` — `auth/`, `dashboard/`, `groups/`, `lessons/`, `live/`, `homework/`, `attendance/`, `grades/`, `messages/`, `settings/`

Each feature folder contains its screen file and a `services/` subfolder for API access.

## Design system

Tokens live in `lib/core/constants/app_colors.dart` and `lib/core/theme/app_theme.dart`:

- Primary `#534AB7` · soft `#EEEDFE`
- Bg `#F5F4F8` · surface `#FFFFFF` · border `#EBEBEB`
- Text `#1A1A2E` / `#6B6B80` / `#A0A0B0`
- Success / Warning / Danger pairs as documented
- Inter via `google_fonts`

Reusable widgets:

- `AppShell` — fixed sidebar (220) + 56-tall top bar
- `Sidebar`, `TopBar`
- `StatCard` / `StatPill`, `GroupIcon`, `GroupDot`, `AvatarInitials`, `AvatarStack`, `StatusBadge`
- `AppRightDrawer` (right-side modal with sticky actions)

## Run

```bash
cd teacher_panel
cp .env.example assets/.env  # optional: override API_BASE_URL / WS_BASE_URL for local dev
flutter pub get
flutter run -d chrome
```

`Environment.apiBaseUrl` / `wsBaseUrl` resolve in this order: **`--dart-define`** → `assets/.env` → in-source default (production API).

## API contract

Auth: `POST /api/v2/auth/login` (rejected unless JWT role is `prof`). Token stored in `shared_preferences` and injected via a Dio interceptor on every request.

Teacher endpoints (see `app/api/src/Core/App.php`):

- `GET /api/teacher/dashboard/summary`
- `GET|POST|PUT|DELETE /api/teacher/groups[/{id}]`
- `POST|DELETE /api/teacher/groups/{id}/students[/{studentId}]`
- `GET /api/teacher/students/search?q=`
- `GET|POST /api/teacher/lessons` (multipart-base64 + FCM notify)
- `GET|POST /api/teacher/live` (Agora token + FCM notify)
- `GET|POST /api/teacher/homework`
- `POST /api/teacher/attendance`, `POST /api/teacher/grades`

Realtime messaging connects to the existing WebSocket server at `WS_BASE_URL`.
