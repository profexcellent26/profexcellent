# 15 — AI Analytics API

Base URL: `https://api.profexcellent.com`

All endpoints require `Authorization: Bearer {token}` and tenant headers.
Access role: `school_admin` (or `super_admin` with tenant context).

---

## GET /api/analytics/overview

Returns AI-ready KPI and trend aggregates.

Query:
- `school_id`

Response 200:
```json
{
  "data": {
    "kpis": {
      "students_count": 812,
      "teachers_count": 42,
      "attendance_rate": 92.4,
      "exams_average": 76.8,
      "fees_collection_rate": 87.2,
      "active_risks_count": 3
    },
    "attendance_trend": [
      {"label":"Jan","value":89.3},
      {"label":"Feb","value":90.1},
      {"label":"Mar","value":92.4}
    ],
    "exams_trend": [
      {"label":"Jan","value":73.4},
      {"label":"Feb","value":74.8},
      {"label":"Mar","value":76.8}
    ],
    "fees_trend": [
      {"label":"Jan","value":82.3},
      {"label":"Feb","value":84.7},
      {"label":"Mar","value":87.2}
    ],
    "risks": [
      {
        "id": 14,
        "title": "Churn risk in Grade 9",
        "severity": "high",
        "affected_count": 18,
        "description": "Attendance and fee delays indicate high dropout risk."
      }
    ],
    "generated_at": "2026-03-23T09:02:12Z"
  }
}
```

---

## GET /api/analytics/reports

Paginated list of generated reports.

Query:
- `school_id`
- `status` (optional: queued|processing|ready|failed)
- `page` (default: 1)

Response 200:
```json
{
  "data": [
    {
      "id": 101,
      "school_id": 5,
      "title": "Monthly AI Report — March 2026",
      "period_label": "Mar 2026",
      "status": "ready",
      "summary_markdown": "## Executive Summary\nAttendance improved by **2.3%**...",
      "recommendations": [
        "Start remediation for Grade 9 mathematics.",
        "Launch payment reminder sequence."
      ],
      "metrics_snapshot": {
        "attendance_rate": 92.4,
        "fees_collection_rate": 87.2
      },
      "created_at": "2026-03-23T09:04:10Z",
      "updated_at": "2026-03-23T09:05:30Z"
    }
  ],
  "current_page": 1,
  "last_page": 3,
  "total": 27
}
```

---

## GET /api/analytics/reports/{id}

Returns one report with markdown summary and recommendations.

Response 200:
```json
{
  "data": {
    "id": 101,
    "school_id": 5,
    "title": "Monthly AI Report — March 2026",
    "period_label": "Mar 2026",
    "status": "ready",
    "summary_markdown": "## Executive Summary\n...",
    "recommendations": ["...", "..."],
    "metrics_snapshot": {"attendance_rate":92.4},
    "created_at": "2026-03-23T09:04:10Z",
    "updated_at": "2026-03-23T09:05:30Z"
  }
}
```

---

## POST /api/analytics/reports/generate

Creates a report generation job.

Body:
```json
{
  "school_id": 5,
  "period_type": "monthly",
  "custom_start_date": null,
  "custom_end_date": null,
  "focus_areas": ["attendance", "exams", "fees"]
}
```

Response 202:
```json
{
  "report_id": 128,
  "status": "queued"
}
```

---

## GET /api/analytics/chat/messages

Returns chat timeline for the school analytics assistant.

Query:
- `school_id`

Response 200:
```json
{
  "data": [
    {
      "id": 901,
      "role": "user",
      "content_markdown": "Why did fees drop this month?",
      "created_at": "2026-03-23T10:10:00Z"
    },
    {
      "id": 902,
      "role": "assistant",
      "content_markdown": "### Likely drivers\n- Late reminders\n- Two unpaid cohorts",
      "created_at": "2026-03-23T10:10:03Z"
    }
  ]
}
```

---

## POST /api/analytics/chat/send

Sends a user prompt and returns the AI markdown response generated on backend.

Body:
```json
{
  "school_id": 5,
  "message": "Give me a 30-day action plan for attendance.",
  "report_id": 101
}
```

Response 200:
```json
{
  "data": {
    "id": 944,
    "role": "assistant",
    "content_markdown": "## 30-Day Attendance Plan\n1. ...",
    "created_at": "2026-03-23T10:20:11Z"
  }
}
```

---

## GET /api/analytics/chat/suggestions

Returns prompt suggestions for quick actions.

Query:
- `school_id`

Response 200:
```json
{
  "data": [
    "Summarize key risks this month",
    "Top 5 actions to improve attendance",
    "Compare exam trends by grade"
  ]
}
```
