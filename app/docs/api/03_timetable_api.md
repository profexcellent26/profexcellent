# Timetable, subjects & rooms API

Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id` (required; validated server-side)

## Subjects

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/subjects?school_id=` | List subjects |
| POST | `/api/subjects` | Create `{ name, code?, color_hex?, description? }` |
| PUT | `/api/subjects/{id}` | Update |
| DELETE | `/api/subjects/{id}` | Delete |

**RBAC:** school_admin (write), teacher (read)

## Class subjects (extends Slice 4)

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/classes/{id}/subjects` | Assigned subjects + teachers |
| POST | `/api/classes/{id}/subjects` | Assign `{ subject_id, teacher_id?, hours_per_week? }` |
| DELETE | `/api/classes/{id}/subjects/{subject_id}` | Unassign |

**RBAC:** school_admin

## Rooms

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/rooms?school_id=` | List rooms |
| POST | `/api/rooms` | Create `{ name, capacity?, type, floor?, building? }` |
| PUT | `/api/rooms/{id}` | Update |
| DELETE | `/api/rooms/{id}` | Delete |

**RBAC:** school_admin (write), teacher (read)

## Timetable

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/timetable?school_id=&class_id=&teacher_id=&academic_year=` | Slots (filtered) |
| POST | `/api/timetable/slots` | Create slot body |
| PUT | `/api/timetable/slots/{id}` | Update |
| DELETE | `/api/timetable/slots/{id}` | Delete |
| POST | `/api/timetable/validate` | Body: slot draft → `{ conflicts: [...] }` |
| GET | `/api/timetable/teacher/{id}` | Teacher weekly schedule |
| GET | `/api/timetable/student/{id}` | Via student’s class |
| GET | `/api/timetable/{class_id}/pdf` | `application/pdf` |

**RBAC:** school_admin (full), teacher (read own + mark), student/parent (read own)

## Substitutions

| Method | Path | Description |
|--------|------|-------------|
| POST | `/api/timetable/substitution` | `{ slot_id, change_date, substitute_teacher_id, reason? }` |
| GET | `/api/timetable/substitutions?school_id=&date=` | List changes |

**RBAC:** school_admin
