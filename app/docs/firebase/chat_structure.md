# Firebase Realtime DB — Chat Structure

## Overview

All chat data lives under `/chats/{chatId}/`. A secondary index `/user_chats/{userId}/{chatId}` allows efficient per-user chat lookups.

---

## Node: `/chats/{chatId}/`

### `metadata`

```json
{
  "type": "direct",
  "school_id": "42",
  "created_at": 1725000000000,
  "participants": {
    "user_1": true,
    "user_2": true
  },
  "last_message": "Bonjour !",
  "last_message_at": 1725001234567,
  "last_sender_id": "user_1",
  "unread_count": {
    "user_1": 0,
    "user_2": 3
  }
}
```

| Field | Type | Description |
|---|---|---|
| `type` | `direct` \| `group` | Chat type |
| `school_id` | string | Multi-tenant isolation |
| `created_at` | timestamp (ms) | Creation date |
| `participants` | `{userId: true}` | Participant map |
| `last_message` | string | Preview of last message |
| `last_message_at` | timestamp (ms) | Last message time |
| `last_sender_id` | string | Last sender |
| `unread_count` | `{userId: int}` | Unread count per user |

### `messages/{messageId}`

```json
{
  "sender_id": "user_1",
  "sender_name": "Karim Benali",
  "sender_avatar": "https://cdn.example.com/avatars/user_1.jpg",
  "content": "Bonjour, comment vas-tu ?",
  "type": "text",
  "file_url": null,
  "file_name": null,
  "read_by": {
    "user_1": 1725001234567,
    "user_2": 1725001290000
  },
  "created_at": 1725001234567,
  "deleted": false
}
```

| Field | Type | Description |
|---|---|---|
| `sender_id` | string | Author user ID |
| `sender_name` | string | Author display name |
| `sender_avatar` | string | Author avatar URL |
| `content` | string | Message text (or file description) |
| `type` | `text` \| `image` \| `file` | Content type |
| `file_url` | string? | Upload URL for image/file |
| `file_name` | string? | Original filename |
| `read_by` | `{userId: timestamp}` | Who has read and when |
| `created_at` | timestamp (ms) | Message creation time |
| `deleted` | boolean | Soft-delete flag |

---

## Node: `/user_chats/{userId}/{chatId}`

```json
{
  "user_1": {
    "chat_abc123": true,
    "group_class5_42": true
  }
}
```

Enables efficient loading of "all chats for user X" without scanning all chats globally.

---

## Security Rules (outline)

```json
{
  "rules": {
    "chats": {
      "$chatId": {
        ".read": "auth != null && root.child('chats/' + $chatId + '/metadata/participants/' + auth.uid).val() === true",
        ".write": "auth != null && root.child('chats/' + $chatId + '/metadata/participants/' + auth.uid).val() === true"
      }
    },
    "user_chats": {
      "$userId": {
        ".read": "auth != null && auth.uid === $userId",
        ".write": "auth != null"
      }
    }
  }
}
```

---

## Chat ID Generation Rules

| Chat type | ID pattern | Example |
|---|---|---|
| Direct | `sorted([userId1, userId2]).join('_') + '_' + schoolId` | `user1_user2_42` |
| Group/Class | `group_` + classId + `_` + schoolId | `group_class5_42` |

---

## Indexes

Firebase requires `.indexOn` for efficient queries:

```json
{
  "rules": {
    "chats": {
      "$chatId": {
        "messages": {
          ".indexOn": ["created_at"]
        }
      }
    }
  }
}
```

---

## Presence / Online Status

```
/presence/{userId}/
  online: boolean
  last_seen: timestamp
```

Set to `online: true` on app foreground via `onDisconnect().set({online: false})`.
