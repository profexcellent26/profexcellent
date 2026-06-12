-- Optional: school contact fields for GET/PUT /api/school/info
-- Run once on existing databases.

ALTER TABLE schools
  ADD COLUMN address VARCHAR(512) NULL AFTER domain,
  ADD COLUMN phone VARCHAR(64) NULL AFTER address,
  ADD COLUMN contact_email VARCHAR(255) NULL AFTER phone,
  ADD COLUMN website VARCHAR(512) NULL AFTER contact_email;
