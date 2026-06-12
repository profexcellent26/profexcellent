-- ProfExcellent — Core multi-tenant schema (starter)
-- MySQL 8+. Adjust engine/charset to your standards.
-- Run in a migration tool (Phinx, Laravel migrations, etc.) in production.

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------------
-- SaaS: plans & schools
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS plans (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(120) NOT NULL,
  slug            VARCHAR(64)  NOT NULL UNIQUE,
  price_monthly   DECIMAL(12,2) NOT NULL DEFAULT 0,
  price_yearly    DECIMAL(12,2) NOT NULL DEFAULT 0,
  features_json   JSON NULL,
  is_active       TINYINT(1) NOT NULL DEFAULT 1,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS schools (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(255) NOT NULL,
  slug            VARCHAR(128) NOT NULL UNIQUE,
  logo_url        VARCHAR(512) NULL,
  domain          VARCHAR(255) NULL,
  primary_color   VARCHAR(16) NULL,
  secondary_color VARCHAR(16) NULL,
  plan_id         BIGINT UNSIGNED NULL,
  status          ENUM('trial','active','suspended','cancelled') NOT NULL DEFAULT 'trial',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_schools_plan FOREIGN KEY (plan_id) REFERENCES plans(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS subscriptions (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id       BIGINT UNSIGNED NOT NULL,
  plan_id         BIGINT UNSIGNED NOT NULL,
  start_date      DATE NOT NULL,
  end_date        DATE NULL,
  status          ENUM('trialing','active','past_due','cancelled') NOT NULL DEFAULT 'trialing',
  stripe_sub_id   VARCHAR(191) NULL,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_sub_school FOREIGN KEY (school_id) REFERENCES schools(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_sub_plan FOREIGN KEY (plan_id) REFERENCES plans(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  KEY idx_subscriptions_school (school_id),
  KEY idx_subscriptions_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- Users (platform accounts; tenant-scoped via school_id NULL for super_admin)
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS users (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  school_id       BIGINT UNSIGNED NULL,
  email           VARCHAR(255) NOT NULL,
  password_hash   VARCHAR(255) NOT NULL,
  name            VARCHAR(255) NOT NULL,
  role            ENUM(
                    'super_admin',
                    'school_admin',
                    'teacher',
                    'student',
                    'parent',
                    'staff'
                  ) NOT NULL,
  avatar_url      VARCHAR(512) NULL,
  status          ENUM('active','invited','suspended') NOT NULL DEFAULT 'active',
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_school FOREIGN KEY (school_id) REFERENCES schools(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  UNIQUE KEY uq_users_email_school (email, school_id),
  KEY idx_users_school (school_id),
  KEY idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Example: link parent ↔ student (detail in later migration)
-- CREATE TABLE parent_student_links (...);

SET FOREIGN_KEY_CHECKS = 1;
