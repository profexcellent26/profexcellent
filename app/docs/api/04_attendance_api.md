# Attendance API (stub)

Base: `/api/attendance/...`  
Headers: `Authorization`, `x-school-id` (tenant), `x-api-key`, `x-locale`.

## Session

- `POST /api/attendance/session/open`  
  Body: `{ "class_id", "date": "YYYY-MM-DD", "subject_id"?: string, "type"?: "daily"|"subject-based" }`  
  Returns: `{ success, data: { session: { id, ... } } }`  
  Roles: `teacher`, `school_admin`

- `GET /api/attendance/sessions?teacher_id=&limit=`  
  Recent sessions for teacher history UI.

## Marking

- `POST /api/attendance/mark`  
  Body: `{ "session_id", "records": [ { "student_id", "status", "arrival_time"?, "excuse"? } ] }`  
  Server: FCM + SMS to parents on absent.  
  Returns: `{ success, data: { parents_notified: number } }`  
  Role: `teacher`

- `PUT /api/attendance/record/{id}`  
  Body: `{ "status", "arrival_time"?, "excuse_reason"? }`  
  Roles: `teacher`, `school_admin`

## Class / student views

- `GET /api/attendance/class/{class_id}?date=YYYY-MM-DD`  
  Returns: `{ success, data: { session, students: [ { student, record? } ] } }`  
  Roles: `teacher`, `school_admin`

- `GET /api/attendance/student/{id}/calendar?month=&year=`  
  Returns day codes for heatmap: `{ success, data: { days: [ { date, status } ] } }`  
  Roles: `school_admin`, `teacher`, `parent` (child), `student` (self)

- `GET /api/attendance/student/{id}/statistics`  
  Returns: `{ present_pct, absent_pct, late_pct, excused_pct, trend }`

## Reports & stats

- `GET /api/attendance/report?school_id=&class_id=&month=&year=`

- `GET /api/attendance/report/pdf?...` — binary PDF

- `GET /api/attendance/statistics?school_id=&class_id=` — class summary

- `GET /api/attendance/at-risk?school_id=` — students below threshold

- `GET /api/attendance/report/excel?...` — optional; 501 if not implemented
