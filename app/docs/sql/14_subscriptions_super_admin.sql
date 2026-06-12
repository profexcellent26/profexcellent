-- ============================================================
-- 14 — SUBSCRIPTIONS & SUPER ADMIN
-- ============================================================

-- ── Extend existing plans table ──────────────────────────────
ALTER TABLE plans
  ADD COLUMN max_students     INT          NULL COMMENT 'NULL = unlimited',
  ADD COLUMN max_teachers     INT          NULL COMMENT 'NULL = unlimited',
  ADD COLUMN max_storage_gb   INT          NOT NULL DEFAULT 5,
  ADD COLUMN features_json    JSON         NULL,
  ADD COLUMN is_visible       TINYINT(1)   NOT NULL DEFAULT 1,
  ADD COLUMN trial_days       INT          NOT NULL DEFAULT 30,
  ADD COLUMN sort_order       INT          NOT NULL DEFAULT 0;

-- ── subscription_invoices ────────────────────────────────────
CREATE TABLE subscription_invoices (
  id                    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id             BIGINT UNSIGNED NOT NULL,
  subscription_id       BIGINT UNSIGNED NOT NULL,
  invoice_number        VARCHAR(30)     NOT NULL DEFAULT '',
  amount                DECIMAL(12,2)   NOT NULL DEFAULT 0,
  currency              ENUM('MAD','EUR','USD') NOT NULL DEFAULT 'MAD',
  period_start          DATE            NOT NULL,
  period_end            DATE            NOT NULL,
  status                ENUM('paid','pending','overdue','cancelled')
                        NOT NULL DEFAULT 'pending',
  payment_method        ENUM('stripe','paypal','bank','manual')
                        NOT NULL DEFAULT 'manual',
  transaction_reference VARCHAR(255)    NULL,
  paid_at               TIMESTAMP       NULL,
  due_date              DATE            NOT NULL,
  created_at            TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_si_school      FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE,
  CONSTRAINT fk_si_subscription FOREIGN KEY (subscription_id)
    REFERENCES subscriptions(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Auto invoice_number trigger: INV-SAAS-001
DELIMITER $$
CREATE TRIGGER trg_invoice_number
BEFORE INSERT ON subscription_invoices
FOR EACH ROW
BEGIN
  DECLARE next_num INT;
  IF NEW.invoice_number = '' THEN
    SELECT COALESCE(MAX(CAST(SUBSTRING(invoice_number, 11) AS UNSIGNED)), 0) + 1
      INTO next_num
      FROM subscription_invoices;
    SET NEW.invoice_number = CONCAT('INV-SAAS-', LPAD(next_num, 3, '0'));
  END IF;
END$$
DELIMITER ;

-- ── school_usage_stats ───────────────────────────────────────
CREATE TABLE school_usage_stats (
  id                    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id             BIGINT UNSIGNED NOT NULL,
  recorded_date         DATE            NOT NULL,
  student_count         INT             NOT NULL DEFAULT 0,
  teacher_count         INT             NOT NULL DEFAULT 0,
  staff_count           INT             NOT NULL DEFAULT 0,
  storage_used_mb       INT             NOT NULL DEFAULT 0,
  active_users_today    INT             NOT NULL DEFAULT 0,
  created_at            TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

  UNIQUE KEY uq_school_date (school_id, recorded_date),
  CONSTRAINT fk_sus_school FOREIGN KEY (school_id)
    REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── platform_settings ────────────────────────────────────────
CREATE TABLE platform_settings (
  id            BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  setting_key   VARCHAR(100)   NOT NULL,
  setting_value TEXT           NOT NULL DEFAULT '',
  description   VARCHAR(255)   NULL,
  updated_by    BIGINT UNSIGNED NULL,
  updated_at    TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP
                               ON UPDATE CURRENT_TIMESTAMP,

  UNIQUE KEY uq_setting_key (setting_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Default platform settings
INSERT INTO platform_settings (setting_key, setting_value, description) VALUES
  ('platform_name',        'ProfExcellent',   'Platform display name'),
  ('support_email',        'support@profexcellent.com', 'Support contact email'),
  ('trial_days_default',   '30',              'Default trial duration in days'),
  ('invoice_prefix',       'INV-SAAS',        'Invoice number prefix'),
  ('currency_default',     'MAD',             'Default billing currency'),
  ('stripe_public_key',    '',                'Stripe publishable key'),
  ('paypal_client_id',     '',                'PayPal client ID');

-- ── Indexes ───────────────────────────────────────────────────
CREATE INDEX idx_si_school_status   ON subscription_invoices (school_id, status);
CREATE INDEX idx_sus_school_date    ON school_usage_stats    (school_id, recorded_date);
CREATE INDEX idx_ps_key             ON platform_settings     (setting_key);
