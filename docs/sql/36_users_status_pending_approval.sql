-- Allow teacher registration flow to set users.status = 'pending_approval'.
-- Run on MySQL if `users.status` is still a narrow ENUM (e.g. active/inactive only).
SET NAMES utf8mb4;

ALTER TABLE users
  MODIFY COLUMN status VARCHAR(32) NOT NULL DEFAULT 'active';
