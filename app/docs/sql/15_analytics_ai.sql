-- ============================================================
-- 15 — AI ANALYTICS
-- ============================================================

CREATE TABLE analytics_reports (
  id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id           BIGINT UNSIGNED NOT NULL,
  generated_by        BIGINT UNSIGNED NOT NULL,
  title               VARCHAR(255)    NOT NULL,
  period_type         ENUM('weekly','monthly','quarterly','yearly','custom')
                      NOT NULL DEFAULT 'monthly',
  period_start        DATE            NULL,
  period_end          DATE            NULL,
  status              ENUM('queued','processing','ready','failed')
                      NOT NULL DEFAULT 'queued',
  summary_markdown    LONGTEXT        NULL,
  recommendations_json JSON           NULL,
  metrics_snapshot_json JSON          NULL,
  error_message       TEXT            NULL,
  created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP
                                      ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_analytics_reports_school FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE analytics_chat_sessions (
  id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id           BIGINT UNSIGNED NOT NULL,
  created_by          BIGINT UNSIGNED NOT NULL,
  context_report_id   BIGINT UNSIGNED NULL,
  title               VARCHAR(255)    NULL,
  created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP
                                      ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_analytics_chat_school FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE,
  CONSTRAINT fk_analytics_chat_report FOREIGN KEY (context_report_id)
    REFERENCES analytics_reports(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE analytics_chat_messages (
  id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  session_id          BIGINT UNSIGNED NOT NULL,
  school_id           BIGINT UNSIGNED NOT NULL,
  role                ENUM('user','assistant','system') NOT NULL DEFAULT 'user',
  content_markdown    LONGTEXT        NOT NULL,
  prompt_tokens       INT             NULL,
  completion_tokens   INT             NULL,
  created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_analytics_messages_session FOREIGN KEY (session_id)
    REFERENCES analytics_chat_sessions(id) ON DELETE CASCADE,
  CONSTRAINT fk_analytics_messages_school FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE analytics_daily_snapshots (
  id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id           BIGINT UNSIGNED NOT NULL,
  recorded_date       DATE            NOT NULL,
  student_count       INT             NOT NULL DEFAULT 0,
  teacher_count       INT             NOT NULL DEFAULT 0,
  attendance_rate     DECIMAL(5,2)    NOT NULL DEFAULT 0.00,
  exams_average       DECIMAL(5,2)    NOT NULL DEFAULT 0.00,
  fees_collection_rate DECIMAL(5,2)   NOT NULL DEFAULT 0.00,
  risk_signals_json   JSON            NULL,
  created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

  UNIQUE KEY uq_analytics_snapshot_school_day (school_id, recorded_date),
  CONSTRAINT fk_analytics_snapshot_school FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_analytics_reports_school_status
  ON analytics_reports (school_id, status);
CREATE INDEX idx_analytics_reports_school_created
  ON analytics_reports (school_id, created_at);
CREATE INDEX idx_analytics_chat_school_updated
  ON analytics_chat_sessions (school_id, updated_at);
CREATE INDEX idx_analytics_messages_school_created
  ON analytics_chat_messages (school_id, created_at);
CREATE INDEX idx_analytics_snapshots_school_date
  ON analytics_daily_snapshots (school_id, recorded_date);
