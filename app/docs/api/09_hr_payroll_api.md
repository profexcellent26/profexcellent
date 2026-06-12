# API Slice 09 — Staff / HR / Payroll

Base URL: `{BASE_URL}/api/`  
Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id: <school_id>` (injected automatically)

---

## Staff Profiles

### List staff
```
GET /api/staff?search=&department=&status=&page=&per_page=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "staff": [
      {
        "id": "1", "user_id": "50", "school_id": "3",
        "employee_id": "STF-001",
        "first_name": "Karim", "last_name": "Bouali",
        "email": "karim@school.com", "photo_url": null,
        "department": "administration",
        "job_title": "Secretary",
        "contract_type": "permanent", "status": "active",
        "join_date": "2020-09-01"
      }
    ],
    "meta": { "current_page": 1, "last_page": 2, "total": 22 }
  }
}
```

### Get staff detail
```
GET /api/staff/{id}
```
Returns profile + leave_balances + recent payslips.

### Create staff member
```
POST /api/staff
```
Body: Creates `users` record (role=staff) + `staff_profiles` in one transaction. Password auto-generated and emailed.
```json
{
  "first_name": "Karim", "last_name": "Bouali",
  "email": "karim@school.com",
  "department": "administration", "job_title": "Secretary",
  "contract_type": "permanent", "join_date": "2020-09-01",
  "phone": "+213555000111", "address": "Alger",
  "structure_id": "2", "base_salary": 45000
}
```

### Update / Delete staff
```
PUT  /api/staff/{id}
DELETE /api/staff/{id}   → soft delete (status=inactive)
```

---

## HR Attendance (teachers + staff)

### Bulk mark attendance
```
POST /api/hr/attendance/bulk
```
Access: `school_admin`
```json
{
  "date": "2025-03-15",
  "records": [
    {
      "employee_id": "42", "employee_type": "teacher",
      "status": "present",
      "check_in": "08:00", "check_out": "16:00"
    },
    {
      "employee_id": "50", "employee_type": "staff",
      "status": "absent", "notes": "Sick"
    }
  ]
}
```
Response `200`: `{ "success": true, "data": { "marked": 18 } }`

### Get daily attendance list
```
GET /api/hr/attendance?date=2025-03-15&department=&employee_type=
```
Response: list of attendance records with employee info.

### Get employee monthly attendance
```
GET /api/hr/attendance/employee/{id}?month=3&year=2025
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "records": [
      { "date": "2025-03-01", "status": "present", "check_in": "08:02" }
    ],
    "summary": {
      "present": 18, "absent": 2, "late": 1, "on_leave": 1, "half_day": 0
    }
  }
}
```

### Get monthly attendance report
```
GET /api/hr/attendance/report?month=3&year=2025
```
Returns aggregated stats per employee.

---

## Leave Types

### List leave types
```
GET /api/leave-types
```

### Create / update leave type
```
POST /api/leave-types
PUT  /api/leave-types/{id}
```
```json
{
  "name": "annual", "days_per_year": 30,
  "carry_forward": true, "requires_approval": true,
  "color_hex": "#10B981"
}
```

---

## Leave Requests

### List requests (admin)
```
GET /api/leave/requests?status=pending&employee_id=
```

### Submit request (teacher/staff)
```
POST /api/leave/request
```
```json
{
  "leave_type_id": "1",
  "start_date": "2025-04-01",
  "end_date": "2025-04-05",
  "reason": "Family event"
}
```
Response `201`: `{ "success": true, "data": { "request": { "id": "12", "total_days": 5, "status": "pending" } } }`

### Review request (admin)
```
PUT /api/leave/requests/{id}/review
```
```json
{ "status": "approved", "review_note": "Approved." }
```

### Cancel own request
```
DELETE /api/leave/requests/{id}
```
Only allowed if status=pending.

### Get leave balance
```
GET /api/leave/balance/{employee_id}?academic_year=2024-2025
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "balances": [
      {
        "leave_type_id": "1", "leave_type_name": "annual",
        "color_hex": "#10B981",
        "entitled_days": 30, "used_days": 8, "remaining_days": 22
      }
    ]
  }
}
```

---

## Salary Structures

### List
```
GET /api/salary-structures
```

### Create / update
```
POST /api/salary-structures
PUT  /api/salary-structures/{id}
```
```json
{
  "name": "Teacher Standard",
  "description": "Default teacher salary",
  "components": [
    { "name": "Base salary", "type": "earning", "calculation_type": "fixed", "value": 0, "sort_order": 1 },
    { "name": "Transport", "type": "earning", "calculation_type": "fixed", "value": 2000, "sort_order": 2 },
    { "name": "CNSS", "type": "deduction", "calculation_type": "percentage", "value": 4.48, "is_taxable": false, "sort_order": 3 },
    { "name": "Income tax", "type": "deduction", "calculation_type": "percentage", "value": 15.0, "is_taxable": true, "sort_order": 4 }
  ]
}
```

### Assign salary to employee
```
POST /api/salary/assign
```
```json
{
  "employee_id": "42", "employee_type": "teacher",
  "structure_id": "1", "base_salary": 60000,
  "effective_from": "2025-01-01"
}
```

### Get employee salary info
```
GET /api/salary/employee/{id}
```

---

## Payroll

### Run payroll
```
POST /api/payroll/run
```
Access: `school_admin`
```json
{ "month": 3, "year": 2025 }
```
Response `201`:
```json
{
  "success": true,
  "data": {
    "payroll_run": {
      "id": "5", "month": 3, "year": 2025,
      "status": "draft",
      "employees_count": 24,
      "total_gross": 1440000,
      "total_deductions": 216000,
      "total_net": 1224000
    }
  }
}
```

### List payroll runs
```
GET /api/payroll/runs
```

### Get payroll run detail (with payslips)
```
GET /api/payroll/runs/{id}
```

### Approve payroll
```
PUT /api/payroll/runs/{id}/approve
```

### Send payslips by email
```
POST /api/payroll/runs/{id}/send-payslips
```

### Download payslip PDF (server-generated)
```
GET /api/payroll/payslip/{id}/pdf
```
Returns `application/pdf` binary or redirects to signed URL.
Access: `school_admin` or own employee.
