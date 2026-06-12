# API Slice 14 — Notifications & Announcements

Base URL: `{BASE_URL}/api/`  
Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id: <school_id>`

---

## Notifications

### List notifications
```
GET /api/notifications?recipient_id=&status=&page=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "notifications": [
      {
        "id": "1", "title": "Absence enregistrée",
        "body": "Votre enfant est absent aujourd'hui.",
        "type": "attendance_absent",
        "channel": "fcm", "status": "delivered",
        "data_json": { "student_id": "12" },
        "sent_at": "2024-10-01T08:00:00Z",
        "read_at": null,
        "created_at": "2024-10-01T07:55:00Z"
      }
    ],
    "meta": { "current_page": 1, "last_page": 3, "total": 52, "unread": 5 }
  }
}
```

### Mark one as read
```
PUT /api/notifications/{id}/read
```

### Mark all as read
```
PUT /api/notifications/read-all?recipient_id=
```

### Unread count
```
GET /api/notifications/unread-count?recipient_id=
```
Response `200`:
```json
{ "success": true, "data": { "count": 5 } }
```

---

## Announcements

### List published
```
GET /api/announcements?status=published&page=
```

### Get one
```
GET /api/announcements/{id}
```

### Create (admin)
```
POST /api/announcements
```
```json
{
  "title": "Réunion parents-enseignants",
  "body": "Une réunion est prévue le 15 novembre...",
  "image_url": null,
  "target_type": "all",
  "target_value": null,
  "priority": "high",
  "expires_at": "2024-11-20T00:00:00Z"
}
```

### Update
```
PUT /api/announcements/{id}
```

### Delete
```
DELETE /api/announcements/{id}
```

### Publish (sends FCM to targets)
```
POST /api/announcements/{id}/publish
```
Response `200`:
```json
{ "success": true, "data": { "recipients_count": 245 } }
```

### Archive
```
POST /api/announcements/{id}/archive
```

---

## FCM Tokens

### Register token
```
POST /api/fcm/token
```
```json
{ "token": "eKjxZ...", "platform": "android" }
```

### Remove token (on logout)
```
DELETE /api/fcm/token
```
```json
{ "token": "eKjxZ..." }
```

---

## Notification Preferences

### Get preferences
```
GET /api/notification-preferences?user_id=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "preferences": [
      { "event_type": "attendance_absent", "fcm_enabled": true, "sms_enabled": false, "email_enabled": true },
      { "event_type": "exam_result",       "fcm_enabled": true, "sms_enabled": false, "email_enabled": true },
      { "event_type": "fee_due",           "fcm_enabled": true, "sms_enabled": true,  "email_enabled": true },
      { "event_type": "new_message",       "fcm_enabled": true, "sms_enabled": false, "email_enabled": false },
      { "event_type": "announcement",      "fcm_enabled": true, "sms_enabled": false, "email_enabled": false }
    ]
  }
}
```

### Save preferences
```
PUT /api/notification-preferences
```
```json
{
  "preferences": {
    "attendance_absent": { "fcm": true,  "sms": false, "email": true  },
    "exam_result":       { "fcm": true,  "sms": false, "email": true  },
    "fee_due":           { "fcm": true,  "sms": true,  "email": true  },
    "new_message":       { "fcm": true,  "sms": false, "email": false },
    "announcement":      { "fcm": true,  "sms": false, "email": false }
  }
}
```

---

## SMS (internal trigger only)
```
POST /api/sms/send
```
```json
{
  "school_id": "42",
  "recipient_phone": "+212600000000",
  "recipient_id": "5",
  "message": "Absence détectée pour votre enfant."
}
```
Access: server-side only (not exposed to clients).
