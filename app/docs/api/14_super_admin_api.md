# 14 — Subscriptions & Super Admin API

Base URL: `https://api.profexcellent.com`

All authenticated endpoints require `Authorization: Bearer {token}`.
Super-admin endpoints additionally require `role=super_admin`.

---

## School Admin — Subscription Endpoints

### GET /api/subscription/current
Returns the current subscription for the school.

**Access:** `school_admin`
**Query:** `school_id=`

**Response 200:**
```json
{
  "id": 1,
  "school_id": 5,
  "plan_id": 2,
  "plan": {
    "id": 2, "name": "Pro", "price_monthly": 499, "price_yearly": 4990,
    "max_students": 500, "max_teachers": 30, "max_storage_gb": 20,
    "features_json": ["attendance","timetable","exams","report_cards","fees",
                      "hr_payroll","library","inventory","chat","admissions"],
    "trial_days": 30, "sort_order": 2
  },
  "status": "active",
  "start_date": "2024-09-01",
  "end_date": "2025-09-01",
  "days_remaining": 187,
  "student_count": 312,
  "teacher_count": 18,
  "storage_used_mb": 4230
}
```

---

### GET /api/subscription/plans
Returns all visible plans (public, no auth required).

**Response 200:**
```json
[
  {
    "id": 1, "name": "Starter", "price_monthly": 199, "price_yearly": 1990,
    "max_students": 150, "max_teachers": 10, "max_storage_gb": 5,
    "features_json": ["attendance","timetable","exams","fees"],
    "trial_days": 30, "sort_order": 1, "is_visible": true
  },
  { "id": 2, "name": "Pro", ... },
  { "id": 3, "name": "Enterprise", "max_students": null, "max_teachers": null, ... }
]
```

---

### POST /api/subscription/upgrade
Upgrades or renews a subscription.

**Access:** `school_admin`
**Body:**
```json
{
  "plan_id": 2,
  "billing_period": "annual",
  "payment_method": "stripe",
  "payment_token": "tok_visa_xxxx"
}
```

**Response 200:**
```json
{
  "subscription": { ...updated subscription... },
  "invoice": { "id": 42, "invoice_number": "INV-SAAS-042", "amount": 4990 }
}
```

---

### GET /api/subscription/invoices
Returns paginated invoices for the school.

**Access:** `school_admin`
**Query:** `school_id=&page=`

**Response 200:**
```json
{
  "data": [
    {
      "id": 42, "invoice_number": "INV-SAAS-042",
      "amount": 4990, "currency": "MAD",
      "period_start": "2024-09-01", "period_end": "2025-09-01",
      "status": "paid", "payment_method": "stripe",
      "paid_at": "2024-09-01T10:00:00Z", "due_date": "2024-09-01"
    }
  ],
  "current_page": 1, "last_page": 2, "total": 12
}
```

---

### GET /api/subscription/invoices/{id}/pdf
Returns a PDF file of the invoice.

**Access:** `school_admin`
**Response:** `application/pdf`

---

## Super Admin Endpoints

All require `role=super_admin`.

---

### GET /api/super-admin/dashboard

**Response 200:**
```json
{
  "total_schools": 142,
  "active_schools": 118,
  "trial_schools": 14,
  "expiring_soon_count": 7,
  "mrr": 58300,
  "arr": 699600,
  "new_schools_this_month": 5,
  "revenue_by_plan": [
    { "plan_name": "Starter", "count": 60, "revenue": 11940 },
    { "plan_name": "Pro",     "count": 50, "revenue": 24950 },
    { "plan_name": "Enterprise", "count": 8, "revenue": 21400 }
  ],
  "recent_signups": [
    { "id": 142, "name": "École Moderne", "plan_name": "Pro",
      "admin_email": "admin@ecole.ma", "created_at": "2024-11-10T08:00:00Z" }
  ],
  "expiring_subscriptions": [
    { "school_id": 55, "school_name": "Ibn Khaldoun", "plan_name": "Starter",
      "end_date": "2024-11-17", "days_remaining": 3 }
  ]
}
```

---

### GET /api/super-admin/schools
**Query:** `status=&plan_id=&search=&page=`

**Response 200:** Paginated list of `SchoolOverviewModel`

---

### GET /api/super-admin/schools/{id}
Returns full school detail including subscription, usage stats, admin user.

---

### PUT /api/super-admin/schools/{id}/status
**Body:** `{ "status": "suspended", "reason": "Payment overdue" }`

---

### PUT /api/super-admin/schools/{id}/plan
**Body:** `{ "plan_id": 3, "override_until": "2025-12-31" }`

---

### GET /api/super-admin/subscriptions
**Query:** `status=&plan_id=&expiring_in_days=7&page=`

---

### PUT /api/super-admin/subscriptions/{id}
**Body:** `{ "end_date": "2025-12-31", "status": "active", "notes": "Manual extension" }`

---

### POST /api/super-admin/subscriptions/manual
**Body:**
```json
{
  "school_id": 42,
  "plan_id": 2,
  "start_date": "2024-11-01",
  "end_date": "2025-11-01",
  "amount": 4990,
  "payment_method": "manual",
  "reference": "BANK-TRF-2024-042"
}
```

---

### GET /api/super-admin/revenue
**Query:** `year=2024&month=11`

**Response 200:**
```json
{
  "mrr": 58300,
  "arr": 699600,
  "churn_rate": 2.1,
  "growth_rate": 8.5,
  "monthly_breakdown": [
    { "month": 1, "year": 2024, "revenue": 48000, "new_schools": 3 },
    ...
  ],
  "revenue_by_plan": [
    { "plan_name": "Starter", "revenue": 11940, "count": 60 }
  ]
}
```

---

### GET /api/super-admin/plans
Returns all plans including hidden ones.

### POST /api/super-admin/plans
### PUT /api/super-admin/plans/{id}
**Body:** `{ "name", "description", "price_monthly", "price_yearly", "max_students", "max_teachers", "max_storage_gb", "features_json", "trial_days", "is_visible", "sort_order" }`

### DELETE /api/super-admin/plans/{id}
Soft delete: sets `is_visible = false` and `sort_order = 999`.

---

### GET /api/super-admin/settings
Returns all platform settings as key-value pairs.

### PUT /api/super-admin/settings
**Body:** `{ "platform_name": "ProfExcellent", "support_email": "...", ... }`
