# Students & classes API (ProfExcellent)

Base URL: `{API_BASE}/`

### Headers (protected routes)

- `Authorization: Bearer <jwt_token>` — required.
- `x-school-id: <school_id>` — required; must match the JWT `school_id` claim (except `super_admin` tokens, which must send `x-school-id` to select the tenant).

### JSON envelope

**Success**

```json
{ "success": true, "data": { } }
```

List endpoints use a top-level `meta` next to `data` (see GET `/api/students` below). Older clients may still send `data.students` + `data.meta`; servers may support both during transition.

**Error**

```json
{ "success": false, "message": "Human-readable message", "errors": { } }
```

- `422` validation: `errors` is an object whose keys are field names and values are arrays of messages.
- Other errors may use an empty object `{}` for `errors`.

**HTTP:** `401` missing/invalid token · `403` role not allowed or tenant mismatch · `422` validation.

---

## GET `/api/students`

**Query:** `search`, `class_id`, `status` (`active|inactive|graduated`), `page`, `per_page`  
**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "school_id": 1,
      "class_id": null,
      "first_name": "…",
      "last_name": "…",
      "gender": "male",
      "date_of_birth": "2012-03-15",
      "photo_url": null,
      "address": null,
      "enrollment_date": "2024-09-01",
      "status": "active",
      "class_name": "CM2 A"
    }
  ],
  "meta": { "current_page": 1, "last_page": 3 }
}
```

**RBAC:** `school_admin`, `teacher`

---

## GET `/api/students/{id}`

**Response:** `student`, optional `parent`, `documents[]`  
**RBAC:** `school_admin`, `teacher`, `parent` (own child only)

---

## POST `/api/students`

**Body:** `{ "student": { ... }, "parent": { ... }, "academic_year": "2025-2026" }`  
**RBAC:** `school_admin` only

---

## PUT `/api/students/{id}`

**Body:** partial `student` / `parent`  
**RBAC:** `school_admin` only

---

## DELETE `/api/students/{id}`

Soft delete: set `status = inactive`  
**RBAC:** `school_admin` only

---

## POST `/api/students/bulk-import`

**Body:** `multipart/form-data`, field `file` (CSV)  
**Response:** `{ "imported": 10, "failed": 2, "errors": ["row 3: ..."] }`  
**RBAC:** `school_admin` only

---

## POST `/api/students/{id}/documents`

**Body:** `multipart/form-data` — `file`, `document_type`  
**RBAC:** `school_admin` only

---

## GET `/api/students/{id}/id-card/pdf`

Returns `application/pdf` bytes.  
**RBAC:** `school_admin`, `teacher`

---

## GET `/api/classes`

**Query:** `academic_year`  
**Response:** `{ "classes": [ ... ] }`  
**RBAC:** `school_admin`, `teacher`

---

## POST `/api/classes`

**Body:** `{ "name", "section", "grade_level", "academic_year", "teacher_id", "capacity" }`  
**RBAC:** `school_admin` only
