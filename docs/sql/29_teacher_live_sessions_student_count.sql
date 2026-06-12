-- Viewer counter for Agora teacher live sessions (idempotent add-column).
SET @db := DATABASE();
SET @exists := (
  SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = @db
    AND TABLE_NAME = 'teacher_live_sessions'
    AND COLUMN_NAME = 'student_count'
);
SET @sql := IF(
  @exists = 0,
  'ALTER TABLE teacher_live_sessions ADD COLUMN student_count INT UNSIGNED NOT NULL DEFAULT 0 AFTER duration_minutes',
  'SELECT 1'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
