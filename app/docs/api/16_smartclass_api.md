# 16 — SmartClass API (Classroom, Annotations, Files, Media)

## Base path: `/api/v1/classroom`

All endpoints require `Authorization: Bearer <JWT>` and `X-School-Id: <schoolId>`.

---

## RBAC Matrix

| Action                  | school_admin | teacher | student | parent |
|-------------------------|:---:|:---:|:---:|:---:|
| List lessons            | ✅   | ✅  | ✅  | ✅  |
| Get lesson detail       | ✅   | ✅  | ✅  | ✅  |
| Create lesson           | ✅   | ✅  | ❌  | ❌  |
| Update lesson           | ✅   | ✅ (own) | ❌ | ❌ |
| Delete lesson           | ✅   | ✅ (own) | ❌ | ❌ |
| Get annotations         | ✅   | ✅  | ❌  | ❌  |
| Save annotations        | ✅   | ✅  | ❌  | ❌  |
| Upload file             | ✅   | ✅  | ❌  | ❌  |
| Delete file             | ✅   | ✅ (own) | ❌ | ❌ |
| List files              | ✅   | ✅  | ✅  | ❌  |

---

## Lessons

### `GET /classroom/lessons`
List lessons for the school.

**Query params:**
- `class_id` (optional)
- `subject_id` (optional)
- `search` (optional)
- `page` (default: 1), `per_page` (default: 20)

**Response:**
```json
{
  "data": [
    {
      "id": "uuid",
      "school_id": "uuid",
      "class_id": "uuid",
      "subject_id": "uuid",
      "title": "Les fractions",
      "description": "Introduction aux fractions",
      "teacher_id": "uuid",
      "teacher_name": "M. Ahmed",
      "class_name": "CM2",
      "subject_name": "Mathématiques",
      "pdf_url": "https://cdn.example.com/lessons/fractions.pdf",
      "video_url": null,
      "files_count": 3,
      "annotations_count": 1,
      "created_at": "2025-09-01T10:00:00Z",
      "updated_at": "2025-09-01T10:00:00Z"
    }
  ],
  "meta": { "current_page": 1, "last_page": 5, "per_page": 20, "total": 87 }
}
```

---

### `GET /classroom/lessons/{lessonId}`
Get a single lesson.

**Response:** `{ "data": { ...lesson } }`

---

### `POST /classroom/lessons`
Create a lesson.

**RBAC:** `school_admin`, `teacher`

**Body (JSON):**
```json
{
  "class_id": "uuid",
  "subject_id": "uuid",
  "title": "Les fractions",
  "description": "...",
  "pdf_url": "https://...",
  "video_url": null
}
```

**Response:** `{ "data": { ...lesson } }`

---

### `PUT /classroom/lessons/{lessonId}`
Update a lesson.

**RBAC:** `school_admin`, `teacher` (own lessons only)

**Body:** same as POST (partial update supported)

---

### `DELETE /classroom/lessons/{lessonId}`
**RBAC:** `school_admin`, `teacher` (own lessons only)

---

## Annotations

### `GET /classroom/lessons/{lessonId}/annotations?page={pageNumber}`
Load saved annotation strokes for one PDF page.

**RBAC:** `school_admin`, `teacher`

**Response:**
```json
{
  "data": {
    "id": "uuid",
    "lesson_id": "uuid",
    "page": 1,
    "strokes": [
      {
        "points": [{"x": 100.0, "y": 200.0}, ...],
        "color": 4294198070,
        "stroke_width": 3.0,
        "is_eraser": false
      }
    ],
    "updated_at": "2025-09-01T11:00:00Z"
  }
}
```
Returns `404` if no annotation saved yet for that page.

---

### `POST /classroom/lessons/{lessonId}/annotations`
Save (upsert) annotations for a page.

**RBAC:** `school_admin`, `teacher`

**Body:**
```json
{
  "lesson_id": "uuid",
  "page": 1,
  "strokes": [ ... ]
}
```

---

## Files

### `GET /classroom/lessons/{lessonId}/files`
List files attached to a lesson.

**RBAC:** `school_admin`, `teacher`, `student`

**Response:**
```json
{
  "data": [
    {
      "id": "uuid",
      "lesson_id": "uuid",
      "name": "exercices_ch3.pdf",
      "url": "https://cdn.example.com/files/uuid.pdf",
      "type": "pdf",
      "size_bytes": 204800,
      "uploaded_at": "2025-09-02T08:30:00Z"
    }
  ]
}
```

---

### `POST /classroom/lessons/{lessonId}/files`
Upload a file (multipart/form-data).

**RBAC:** `school_admin`, `teacher`

**Body:** `multipart/form-data`
- `file` — binary
- `lesson_id` — uuid

**Response:** `{ "data": { ...file } }`

---

### `DELETE /classroom/files/{fileId}`
**RBAC:** `school_admin`, `teacher` (own files only)

---

## Suggested PHP Controller

```php
<?php
// app/api/src/Controllers/ClassroomController.php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Services\TenantContext;
use ProfExcellent\Services\StorageService;
use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;

final class ClassroomController
{
    // ── Lessons ──────────────────────────────────────────────────────────────

    public function listLessons(Request $req, Response $res): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher', 'student', 'parent']);
        $schoolId = TenantContext::schoolId($req);
        $q = $req->getQueryParams();

        // Query: SELECT l.*, c.name AS class_name, s.name AS subject_name,
        //        t.name AS teacher_name,
        //        (SELECT COUNT(*) FROM lesson_files WHERE lesson_id = l.id) AS files_count,
        //        (SELECT COUNT(DISTINCT page) FROM lesson_annotations WHERE lesson_id = l.id) AS annotations_count
        // FROM lessons l
        // LEFT JOIN classes c ON c.id = l.class_id
        // LEFT JOIN subjects s ON s.id = l.subject_id
        // LEFT JOIN users t ON t.id = l.teacher_id
        // WHERE l.school_id = :school_id
        // [AND l.class_id = :class_id]
        // [AND l.subject_id = :subject_id]
        // [AND (l.title LIKE :search OR l.description LIKE :search)]
        // ORDER BY l.created_at DESC
        // LIMIT :per_page OFFSET :offset

        // ... implementation ...
        return $res->withJson(['data' => [], 'meta' => []]);
    }

    public function createLesson(Request $req, Response $res): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher']);
        $body = (array) $req->getParsedBody();

        // Validate: class_id, subject_id, title required
        // INSERT INTO lessons (id, school_id, class_id, subject_id, title, description, teacher_id, pdf_url, video_url)
        // VALUES (uuid(), :school_id, :class_id, :subject_id, :title, :description, :teacher_id, :pdf_url, :video_url)

        return $res->withJson(['data' => []])->withStatus(201);
    }

    // ── Annotations ──────────────────────────────────────────────────────────

    public function getAnnotation(Request $req, Response $res, array $args): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher']);
        // SELECT * FROM lesson_annotations
        // WHERE lesson_id = :lesson_id AND page = :page
        // LIMIT 1
        return $res->withJson(['data' => null]);
    }

    public function saveAnnotation(Request $req, Response $res, array $args): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher']);
        $body = (array) $req->getParsedBody();

        // INSERT INTO lesson_annotations (id, lesson_id, page, strokes_json, updated_at)
        // VALUES (uuid(), :lesson_id, :page, :strokes_json, NOW())
        // ON DUPLICATE KEY UPDATE strokes_json = :strokes_json, updated_at = NOW()

        return $res->withJson(['success' => true]);
    }

    // ── Files ─────────────────────────────────────────────────────────────────

    public function listFiles(Request $req, Response $res, array $args): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher', 'student']);
        // SELECT * FROM lesson_files WHERE lesson_id = :lesson_id ORDER BY uploaded_at DESC
        return $res->withJson(['data' => []]);
    }

    public function uploadFile(Request $req, Response $res, array $args): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher']);
        $files = $req->getUploadedFiles();
        $file = $files['file'] ?? null;

        if ($file === null || $file->getError() !== UPLOAD_ERR_OK) {
            return $res->withJson(['message' => 'Invalid file'])->withStatus(422);
        }

        // Move to storage: StorageService::store($file, "lessons/{$args['lessonId']}")
        // INSERT INTO lesson_files (id, lesson_id, name, url, type, size_bytes, uploaded_at)

        return $res->withJson(['data' => []])->withStatus(201);
    }

    public function deleteFile(Request $req, Response $res, array $args): Response
    {
        TenantContext::assertRole($req, ['school_admin', 'teacher']);
        // Verify ownership, then:
        // DELETE FROM lesson_files WHERE id = :file_id
        // StorageService::delete($url)
        return $res->withJson(['success' => true]);
    }
}
```

---

## Suggested DB Schema (MySQL)

```sql
-- Lessons table
CREATE TABLE lessons (
    id          CHAR(36)     NOT NULL PRIMARY KEY,
    school_id   CHAR(36)     NOT NULL,
    class_id    CHAR(36)     NOT NULL,
    subject_id  CHAR(36)     NOT NULL,
    teacher_id  CHAR(36)         NULL,
    title       VARCHAR(255) NOT NULL,
    description TEXT             NULL,
    pdf_url     TEXT             NULL,
    video_url   TEXT             NULL,
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_lessons_school (school_id),
    INDEX idx_lessons_class  (class_id)
);

-- Per-page annotations
CREATE TABLE lesson_annotations (
    id          CHAR(36)  NOT NULL PRIMARY KEY,
    lesson_id   CHAR(36)  NOT NULL,
    page        SMALLINT  NOT NULL DEFAULT 1,
    strokes_json LONGTEXT NOT NULL COMMENT 'JSON array of strokes',
    teacher_id  CHAR(36)      NULL,
    updated_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_annotation_lesson_page (lesson_id, page),
    INDEX idx_annotation_lesson (lesson_id)
);

-- Lesson files
CREATE TABLE lesson_files (
    id          CHAR(36)     NOT NULL PRIMARY KEY,
    lesson_id   CHAR(36)     NOT NULL,
    uploader_id CHAR(36)         NULL,
    name        VARCHAR(255) NOT NULL,
    url         TEXT         NOT NULL,
    type        ENUM('pdf','video','image','other') NOT NULL DEFAULT 'other',
    size_bytes  INT UNSIGNED     NULL,
    uploaded_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_lesson_files_lesson (lesson_id)
);
```

---

## Routes registration (App.php)

```php
// In app/api/src/Core/App.php — add inside _registerRoutes():

// SmartClass
$app->get('/classroom/lessons',                   [ClassroomController::class, 'listLessons']);
$app->get('/classroom/lessons/{lessonId}',        [ClassroomController::class, 'getLesson']);
$app->post('/classroom/lessons',                  [ClassroomController::class, 'createLesson']);
$app->put('/classroom/lessons/{lessonId}',        [ClassroomController::class, 'updateLesson']);
$app->delete('/classroom/lessons/{lessonId}',     [ClassroomController::class, 'deleteLesson']);

$app->get('/classroom/lessons/{lessonId}/annotations', [ClassroomController::class, 'getAnnotation']);
$app->post('/classroom/lessons/{lessonId}/annotations',[ClassroomController::class, 'saveAnnotation']);

$app->get('/classroom/lessons/{lessonId}/files',  [ClassroomController::class, 'listFiles']);
$app->post('/classroom/lessons/{lessonId}/files', [ClassroomController::class, 'uploadFile']);
$app->delete('/classroom/files/{fileId}',         [ClassroomController::class, 'deleteFile']);
```
