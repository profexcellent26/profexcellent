# API Slice 13 — Library Management

Base URL: `{BASE_URL}/api/library/`  
Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id: <school_id>`

---

## Books

### List books
```
GET /api/library/books?search=&category_id=&language=&status=&is_digital=&page=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "books": [
      {
        "id": "1", "title": "Le Petit Prince",
        "author": "Antoine de Saint-Exupéry",
        "category_id": "2", "category_name": "Littérature",
        "isbn": "978-2-07-040850-4",
        "total_copies": 3, "available_copies": 1,
        "language": "fr", "status": "available",
        "cover_url": "https://cdn.example.com/cover1.jpg",
        "is_digital": false, "location_shelf": "A-12"
      }
    ],
    "meta": { "current_page": 1, "last_page": 5, "total": 87 }
  }
}
```

### Get book detail
```
GET /api/library/books/{id}
```
Returns book + recent issues list.

### Get book by QR code
```
GET /api/library/books/qr/{qr_code}
```
Returns book detail or `404`.

### Create book
```
POST /api/library/books
```
```json
{
  "title": "Le Petit Prince",
  "author": "Antoine de Saint-Exupéry",
  "category_id": 2,
  "isbn": "978-2-07-040850-4",
  "total_copies": 3,
  "language": "fr",
  "location_shelf": "A-12"
}
```

### Update book
```
PUT /api/library/books/{id}
```

### Delete book
```
DELETE /api/library/books/{id}
```
Only if `available_copies == total_copies` (nothing currently issued).

---

## Categories

### List
```
GET /api/library/categories
```

### Create
```
POST /api/library/categories
```
```json
{ "name": "Sciences", "color_hex": "#2196F3", "description": "..." }
```

### Update
```
PUT /api/library/categories/{id}
```

---

## Issues & Returns

### Issue a book
```
POST /api/library/issue
```
```json
{
  "book_id": "1",
  "borrower_id": "42",
  "borrower_type": "student",
  "due_date": "2024-10-15"
}
```
Validations:
- `available_copies > 0`
- borrower count < max (from `library_settings`)
- borrower has no overdue + unpaid fine

Response `201`:
```json
{
  "success": true,
  "data": {
    "issue": { "id": "7", "issue_date": "2024-10-01", "due_date": "2024-10-15", ... }
  }
}
```

### Return a book
```
POST /api/library/return/{issue_id}
```
```json
{ "condition": "good", "notes": "" }
```
Calculates fine if `return_date > due_date`:  
`fine = days_overdue × fine_per_day`

Response `200`:
```json
{
  "success": true,
  "data": {
    "issue": { "status": "returned", "fine_amount": 5.00, "fine_paid": false }
  }
}
```

### List issues
```
GET /api/library/issues?status=&borrower_id=&borrower_type=&page=
```

### Overdue issues
```
GET /api/library/issues/overdue
```
Returns issues where `due_date < today AND status = issued`, with `days_overdue` computed.

### Borrower history
```
GET /api/library/borrower/{id}/history?borrower_type=
```

---

## Fines

### Pay fine
```
POST /api/library/fines/{issue_id}/pay
```
```json
{ "amount_paid": 5.00 }
```

---

## Settings

### Get
```
GET /api/library/settings
```

### Update
```
PUT /api/library/settings/{school_id}
```
```json
{
  "max_books_per_student": 2,
  "max_books_per_staff": 5,
  "loan_duration_days": 14,
  "fine_per_day": 2.00,
  "fine_currency": "MAD",
  "reminder_days_before": 3
}
```

---

## Reports

### Monthly report
```
GET /api/library/report?month=10&year=2024
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "report": {
      "total_issues": 45,
      "total_returns": 38,
      "overdue_count": 7,
      "fines_collected": 35.00,
      "top_books": [
        { "book_id": "1", "title": "Le Petit Prince", "issue_count": 8 }
      ],
      "active_borrowers": 22
    }
  }
}
```
