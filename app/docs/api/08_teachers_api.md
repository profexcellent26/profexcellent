# API Slice 08 — Teacher Management

Base URL: `{BASE_URL}/api/`  
Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id: <school_id>` (injected automatically by Flutter client)

---

## Teachers

### List teachers
```
GET /api/teachers
```
Query parameters:

| Param | Type | Description |
|---|---|---|
| `school_id` | string | Tenant filter (also from header) |
| `search` | string | Full-text search on name, employee_id, specialization |
| `subject_id` | string | Filter by assigned subject |
| `status` | string | `active` \| `inactive` \| `on_leave` |
| `page` | int | Default 1 |
| `per_page` | int | Default 20 |

Response `200`:
```json
{
  "success": true,
  "data": {
    "teachers": [
      {
        "id": "1",
        "user_id": "42",
        "school_id": "3",
        "employee_id": "TCH-001",
        "first_name": "Ahmed",
        "last_name": "Benali",
        "email": "ahmed@school.com",
        "photo_url": "https://cdn.example.com/photo.jpg",
        "specialization": "Mathematics",
        "years_experience": 8,
        "contract_type": "permanent",
        "status": "active",
        "avg_rating": 4.3,
        "rating_count": 12,
        "subjects": [
          { "id": "5", "name": "Maths", "color": "#4F46E5" }
        ]
      }
    ],
    "meta": {
      "current_page": 1,
      "last_page": 3,
      "per_page": 20,
      "total": 47
    }
  }
}
```

---

### Get teacher detail
```
GET /api/teachers/{id}
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "teacher": {
      "id": "1",
      "user_id": "42",
      "school_id": "3",
      "employee_id": "TCH-001",
      "first_name": "Ahmed",
      "last_name": "Benali",
      "email": "ahmed@school.com",
      "photo_url": null,
      "specialization": "Mathematics",
      "qualifications": "MSc Mathematics, CAPES",
      "years_experience": 8,
      "phone": "+213 555 123 456",
      "address": "12 Rue des Fleurs, Alger",
      "join_date": "2016-09-01",
      "contract_type": "permanent",
      "status": "active",
      "bio": "Passionate educator with 8 years of experience.",
      "avg_rating": 4.3,
      "rating_count": 12,
      "created_at": "2016-09-01T08:00:00Z",
      "updated_at": "2024-01-15T10:30:00Z"
    },
    "subjects": [
      { "id": "5", "name": "Maths", "color": "#4F46E5", "classes": ["3A", "4B"] }
    ],
    "classes": [
      { "id": "12", "name": "3A", "students_count": 30 },
      { "id": "15", "name": "4B", "students_count": 28 }
    ],
    "documents": [
      {
        "id": "7",
        "document_type": "cv",
        "file_name": "ahmed_cv.pdf",
        "file_url": "https://cdn.example.com/docs/ahmed_cv.pdf",
        "uploaded_at": "2024-01-10T09:00:00Z"
      }
    ],
    "stats": {
      "classes_count": 2,
      "students_count": 58,
      "avg_rating": 4.3,
      "rating_count": 12
    }
  }
}
```

---

### Create teacher
```
POST /api/teachers
```
Body (JSON): Creates `users` record (role=teacher) + `teacher_profiles` in one transaction.
```json
{
  "first_name": "Ahmed",
  "last_name": "Benali",
  "email": "ahmed@school.com",
  "photo_url": null,
  "specialization": "Mathematics",
  "qualifications": "MSc Mathematics",
  "years_experience": 8,
  "phone": "+213 555 123 456",
  "address": "12 Rue des Fleurs, Alger",
  "join_date": "2016-09-01",
  "contract_type": "permanent",
  "status": "active",
  "bio": "Passionate educator.",
  "subjects": [
    { "subject_id": "5", "class_ids": ["12", "15"] }
  ]
}
```
The server auto-generates a password and sends it to the teacher's email.

Response `201`:
```json
{
  "success": true,
  "data": {
    "teacher": { "id": "1", "employee_id": "TCH-001", ... }
  }
}
```

---

### Update teacher
```
PUT /api/teachers/{id}
```
Body: same fields as POST (all optional). Password not updated here.

Response `200`:
```json
{ "success": true, "data": { "teacher": { ... } } }
```

---

### Delete teacher (soft delete)
```
DELETE /api/teachers/{id}
```
Sets `status = inactive` on `teacher_profiles`. Does **not** delete the `users` record.

Response `200`:
```json
{ "success": true }
```

---

## Subject Assignments

### List assignments
```
GET /api/teachers/{id}/assignments?academic_year=2024-2025
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "assignments": [
      {
        "id": "10",
        "teacher_id": "1",
        "subject_id": "5",
        "subject_name": "Maths",
        "subject_color": "#4F46E5",
        "class_id": "12",
        "class_name": "3A",
        "students_count": 30,
        "academic_year": "2024-2025",
        "is_primary": true
      }
    ]
  }
}
```

### Save assignments (batch upsert)
```
POST /api/teachers/{id}/assignments
```
Body:
```json
{
  "academic_year": "2024-2025",
  "assignments": [
    { "subject_id": "5", "class_id": "12" },
    { "subject_id": "5", "class_id": "15" },
    { "subject_id": "7", "class_id": "12" }
  ]
}
```
Replaces all assignments for this teacher + academic_year.

Response `200`:
```json
{ "success": true, "data": { "created": 3, "removed": 1 } }
```

### Delete single assignment
```
DELETE /api/teachers/{id}/assignments/{assignment_id}
```
Response `200`:
```json
{ "success": true }
```

---

## Documents

### Upload document
```
POST /api/teachers/{id}/documents
Content-Type: multipart/form-data
```
Fields:
- `document_type`: `cv` | `diploma` | `contract` | `id` | `other`
- `file`: binary file

Response `201`:
```json
{
  "success": true,
  "data": {
    "document": {
      "id": "8",
      "document_type": "cv",
      "file_name": "ahmed_cv.pdf",
      "file_url": "https://cdn.example.com/docs/ahmed_cv.pdf",
      "uploaded_at": "2024-03-22T10:00:00Z"
    }
  }
}
```

### Delete document
```
DELETE /api/teachers/{id}/documents/{doc_id}
```
Response `200`:
```json
{ "success": true }
```

---

## Performance

### Get performance stats
```
GET /api/teachers/{id}/performance?academic_year=2024-2025
```
Aggregates data from `attendance_records`, `exam_results`, `teacher_ratings`.

Response `200`:
```json
{
  "success": true,
  "data": {
    "avg_rating": 4.3,
    "rating_count": 12,
    "classes_taught": 2,
    "students_count": 58,
    "attendance_rate": 96.4,
    "exam_completion_rate": 88.0,
    "monthly_attendance": [
      { "month": "Sep", "rate": 98.0 },
      { "month": "Oct", "rate": 97.5 },
      { "month": "Nov", "rate": 95.0 },
      { "month": "Dec", "rate": 94.0 },
      { "month": "Jan", "rate": 96.5 },
      { "month": "Feb", "rate": 97.0 }
    ],
    "rating_comments": [
      {
        "student_name": "Sara M.",
        "rating": 5,
        "comment": "Very clear explanations.",
        "created_at": "2024-02-10T00:00:00Z"
      }
    ]
  }
}
```

---

## Schedule

### Get teacher schedule
```
GET /api/teachers/{id}/schedule?academic_year=2024-2025
```
Reads from `timetable_slots` filtered by teacher.

Response `200`:
```json
{
  "success": true,
  "data": {
    "slots": [
      {
        "id": "33",
        "day_of_week": 1,
        "start_time": "08:00",
        "end_time": "09:00",
        "subject_name": "Maths",
        "subject_color": "#4F46E5",
        "class_name": "3A",
        "room_name": "Room 12",
        "teacher_id": "1",
        "teacher_name": "Ahmed Benali"
      }
    ]
  }
}
```
