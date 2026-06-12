-- ============================================================
-- Slice 14 — Notifications & Announcements
-- ============================================================

-- ------------------------------------------------------------
-- 1. notifications
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    recipient_id    BIGINT UNSIGNED NOT NULL,
    title           VARCHAR(255) NOT NULL,
    body            TEXT NOT NULL,
    data_json       JSON NULL,
    type            ENUM(
                      'attendance_absent','exam_result',
                      'fee_due','fee_overdue','new_message',
                      'announcement','leave_approved',
                      'leave_rejected','admission_update',
                      'report_card'
                    ) NOT NULL DEFAULT 'announcement',
    channel         ENUM('fcm','sms','email','in_app') NOT NULL DEFAULT 'fcm',
    status          ENUM('pending','sent','delivered','failed','read') NOT NULL DEFAULT 'pending',
    sent_at         DATETIME NULL,
    read_at         DATETIME NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notif_school     FOREIGN KEY (school_id)    REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_recipient  FOREIGN KEY (recipient_id) REFERENCES users(id)   ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2. announcements
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS announcements (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    author_id       BIGINT UNSIGNED NOT NULL,
    title           VARCHAR(255) NOT NULL,
    body            TEXT NOT NULL,
    image_url       VARCHAR(2048) NULL,
    target_type     ENUM('all','role','class') NOT NULL DEFAULT 'all',
    target_value    VARCHAR(100) NULL,
    priority        ENUM('normal','high','urgent') NOT NULL DEFAULT 'normal',
    status          ENUM('draft','published','archived') NOT NULL DEFAULT 'draft',
    published_at    DATETIME NULL,
    expires_at      DATETIME NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ann_school  FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_ann_author  FOREIGN KEY (author_id) REFERENCES users(id)   ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 3. notification_preferences
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notification_preferences (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id         BIGINT UNSIGNED NOT NULL,
    school_id       BIGINT UNSIGNED NOT NULL,
    event_type      VARCHAR(50) NOT NULL,
    fcm_enabled     BOOLEAN NOT NULL DEFAULT TRUE,
    sms_enabled     BOOLEAN NOT NULL DEFAULT FALSE,
    email_enabled   BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uq_pref (user_id, event_type),
    CONSTRAINT fk_pref_user   FOREIGN KEY (user_id)   REFERENCES users(id)   ON DELETE CASCADE,
    CONSTRAINT fk_pref_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 4. fcm_tokens (FCM device tokens per user)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fcm_tokens (
    id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id     BIGINT UNSIGNED NOT NULL,
    token       VARCHAR(500) NOT NULL,
    platform    ENUM('android','ios','web') NOT NULL DEFAULT 'android',
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE KEY uq_token (token),
    CONSTRAINT fk_fcm_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Performance indexes
-- ------------------------------------------------------------
CREATE INDEX idx_notif_recipient      ON notifications(school_id, recipient_id);
CREATE INDEX idx_notif_status         ON notifications(school_id, status);
CREATE INDEX idx_notif_read           ON notifications(recipient_id, read_at);
CREATE INDEX idx_ann_school_status    ON announcements(school_id, status, published_at);
