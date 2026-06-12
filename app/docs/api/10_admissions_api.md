# API Slice 12 — Admissions Module

Base URL: `{BASE_URL}/api/`  
Auth: `Authorization: Bearer <token>` (unless marked **PUBLIC**)  
Tenant: `x-school-id: <school_id>` (authenticated routes only)

---

## Public Endpoints (no JWT required)

### School info for public form
```
GET /api/admissions/school/{domain}/info
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "school": {
      "name": "École Internationale Al-Hikmah",
      "logo_url": "https://cdn.example.com/logo.png",
      "city": "Casablanca",
      "enrollment_open": true,
      "current_year": "2024-2025",
      "open_classes": ["CP", "CE1", "CE2", "CM1", "CM2", "6ème"]
    }
  }
}
```

### Submit public application
```
POST /api/admissions/apply
Content-Type: multipart/form-data
```
**PUBLIC — no authentication required**

Form fields:
```
school_id, academic_year_id,
applicant_first_name, applicant_last_name,
gender, date_of_birth, nationality,
applying_for_class, previous_school, previous_class,
previous_grade_average,
father_name, father_phone, father_email, father_occupation,
mother_name, mother_phone, mother_email, mother_occupation,
address, city,
medical_notes, special_needs, referral_source,
documents[]: (files — birth_cert, report_card, photo)
```
Response `201`:
```json
{
  "success": true,
  "data": {
    "application_number": "APP-2024-001",
    "message": "Votre dossier a bien été soumis. Vous serez contacté sous 48h."
  }
}
```

---

## Authenticated Endpoints

### List applications
```
GET /api/admissions?status=&academic_year_id=&search=&page=
```
Access: `school_admin`  
Response `200`:
```json
{
  "success": true,
  "data": {
    "applications": [
      {
        "id": "1", "application_number": "APP-2024-001",
        "applicant_first_name": "Youssef", "applicant_last_name": "El Amrani",
        "applying_for_class": "6ème",
        "father_name": "Hassan El Amrani", "father_phone": "+212600001234",
        "status": "under_review",
        "submitted_at": "2024-09-15T10:30:00Z",
        "days_since": 5
      }
    ],
    "meta": { "current_page": 1, "last_page": 3, "total": 47 }
  }
}
```

### Get application detail
```
GET /api/admissions/{id}
```
Returns full admission form + documents + interviews + decision.

### Update status
```
PUT /api/admissions/{id}/status
```
```json
{ "status": "under_review" }
```

### Schedule interview
```
POST /api/admissions/{id}/interview
```
```json
{
  "scheduled_date": "2024-09-22",
  "scheduled_time": "10:00",
  "interviewer_id": "5",
  "location": "Bureau de la direction"
}
```
Response `201`: `{ "success": true, "data": { "interview": { "id": "3", ... } } }`

### Record interview result
```
PUT /api/admissions/{id}/interview/{iid}
```
```json
{ "result": "passed", "result_notes": "Bon niveau en mathématiques." }
```

### Make decision
```
POST /api/admissions/{id}/decision
```
```json
{
  "decision": "accepted",
  "reason": "Excellent dossier",
  "assigned_class_id": "7"
}
```
- On `accepted`: generates acceptance letter PDF, sends congratulation email
- On `rejected`: sends rejection email with reason
- On `waitlisted`: adds to waiting list

### Enroll student
```
POST /api/admissions/{id}/enroll
```
- Creates `students` record from admission data
- Creates `users` record for parent (role=parent)
- Sends login credentials by email
- Updates `admission_decisions.enrolled = true`

Response `200`: `{ "success": true, "data": { "student_id": "42", "parent_user_id": "89" } }`

### Download letter PDF
```
GET /api/admissions/{id}/letter/pdf
```
Returns `application/pdf` (or signed URL).  
Access: `school_admin`

### Statistics
```
GET /api/admissions/statistics?academic_year_id=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "stats": {
      "total_applications": 47,
      "under_review": 12,
      "interviews_scheduled": 8,
      "accepted": 18,
      "rejected": 5,
      "enrolled": 15,
      "waitlisted": 2
    }
  }
}
```

---

## Academic Years

### List
```
GET /api/academic-years
```

### Create
```
POST /api/academic-years
```
```json
{
  "name": "2025-2026",
  "start_date": "2025-09-01",
  "end_date": "2026-06-30",
  "enrollment_open": false,
  "max_capacity": 300
}
```

### Update
```
PUT /api/academic-years/{id}
```

### Set as current
```
PUT /api/academic-years/{id}/set-current
```
Sets `is_current = true` for this year and `false` for all others.
