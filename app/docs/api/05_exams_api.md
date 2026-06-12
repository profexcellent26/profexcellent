# Exams & gradebook API (stub)

## Exams

- `GET /api/exams?school_id=&class_id=&subject_id=&period_id=&status=`
- `POST /api/exams`
- `PUT /api/exams/{id}`
- `DELETE /api/exams/{id}`
- `GET /api/exams/upcoming?school_id=&days=7`

## Results

- `GET /api/exams/{id}/results`
- `POST /api/exams/{id}/results/bulk`  
  Body: `[{ "student_id", "score", "comment", "is_absent" }]`
- `PUT /api/exam-results/{id}`
- `POST /api/exams/{id}/publish` — FCM to students/parents

## Gradebook

- `GET /api/gradebook/student/{id}?period_id=&academic_year=`
- `GET /api/gradebook/class/{id}?period_id=`
- `POST /api/gradebook/compute?class_id=&period_id=`

## Academic periods

- `GET /api/academic-periods?school_id=`
- `POST /api/academic-periods`
- `PUT /api/academic-periods/{id}`

## Grade scales

- `GET /api/grade-scales?school_id=`
- `POST /api/grade-scales`
- `PUT /api/grade-scales/{id}`
