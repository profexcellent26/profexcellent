# ProfExcellent — Monorepo

> A complete LMS (Learning Management System) platform with Flutter apps, PHP API, marketing website, and real-time features.

---

## 👨‍💻 Developer

| | |
|---|---|
| **Developer** | Marouan Bahtit |
| **Company** | Bestcrea LLC |
| **GitHub** | [github.com/Bestcrea](https://github.com/Bestcrea) |
| **Website** | [bestcrea.com](https://bestcrea.com) |
| **Email** | bahtitmarouan@gmail.com / contact@bestcrea.com |
| **Phone** | +212 636 499 140 |
| **WhatsApp** | [Chat on WhatsApp](https://wa.me/message/AHNK3DLMPNHQO1) |

---

## 📁 Repository Map

```
profexcellent/
├── app/                    ← Main Flutter app (LMS + admin + student + parent)
│   ├── lib/features/           admin · teacher · student · shared · auth · parent
│   ├── lib/legacy/app/         Original LMS storefront
│   └── api/                    PHP REST API → api.profexcellent.net
│
├── teacher_panel/          ← Standalone teacher app (web + Android Play Store)
│   └── lib/features/           groups · lessons · homework · live · grades…
│
├── website/                ← Marketing site (profexcellent.net)
├── realtime/live-chat-ws/  ← WebSocket live chat
├── docs/                   ← Guides + SQL migrations
├── admin_panel/            ← Docs + shortcut to admin source code
└── web/                    ← Old Flutter web build (not the marketing site)
```

---

## 📱 Two Flutter Apps

| App | Folder | Android Package |
|---|---|---|
| Main (LMS) | `app/` | `com.profexcellent.app` |
| Teacher | `teacher_panel/` | `com.profexcellent.profexcellent_teacher` |

---

## 🚀 Getting Started

### Main App
```bash
cd app
flutter pub get
flutter run
```

### Teacher Panel
```bash
cd teacher_panel
flutter pub get
flutter run
```

### PHP API
```bash
cd app/api
# Deploy to api.profexcellent.net
```

---

## 📄 Documentation

| File | Description |
|---|---|
| `README.md` | Full monorepo guide (this file) |
| `PROJECT_STATUS.md` | Current project layout and status |
| `docs/README.md` | Documentation and SQL migration index |
| `app/README.md` | Main app structure and commands |
| `web/README.md` | Legacy build vs marketing site |

---

## 🔗 Links

- **Platform:** [profexcellent.net](https://profexcellent.net)
- **API:** [api.profexcellent.net](https://api.profexcellent.net)
- **GitHub:** [github.com/profexcellent26/profexcellent](https://github.com/profexcellent26/profexcellent)

---

*Built with ❤️ by [Bestcrea LLC](https://bestcrea.com)*
