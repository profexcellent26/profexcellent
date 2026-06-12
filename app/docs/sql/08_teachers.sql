-- ============================================================
-- Slice 10 — Teacher Management
-- ============================================================

-- ------------------------------------------------------------
-- 1. teacher_profiles
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_profiles (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id         BIGINT UNSIGNED NOT NULL,
    school_id       BIGINT UNSIGNED NOT NULL,

    -- Auto-generated employee ID: TCH-001, TCH-002, …
    employee_id     VARCHAR(20)     NOT NULL,

    specialization  VARCHAR(150)    NULL,
    qualifications  TEXT            NULL,   -- JSON array or free text
    years_experience TINYINT UNSIGNED DEFAULT 0,

    phone           VARCHAR(30)     NULL,
    address         TEXT            NULL,

    join_date       DATE            NULL,
    contract_type   ENUM('permanent','contract','part_time') NOT NULL DEFAULT 'permanent',
    status          ENUM('active','inactive','on_leave')     NOT NULL DEFAULT 'active',

    bio             TEXT            NULL,

    created_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_tp_user   FOREIGN KEY (user_id)   REFERENCES users(id)   ON DELETE CASCADE,
    CONSTRAINT fk_tp_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    UNIQUE KEY uq_tp_employee (school_id, employee_id),
    UNIQUE KEY uq_tp_user    (school_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Auto-increment employee_id trigger (TCH-001 …)
DELIMITER $$
CREATE TRIGGER trg_teacher_employee_id
BEFORE INSERT ON teacher_profiles
FOR EACH ROW
BEGIN
    DECLARE next_num INT;
    IF NEW.employee_id IS NULL OR NEW.employee_id = '' THEN
        SELECT COALESCE(MAX(CAST(SUBSTRING(employee_id, 5) AS UNSIGNED)), 0) + 1
          INTO next_num
          FROM teacher_profiles
         WHERE school_id = NEW.school_id;
        SET NEW.employee_id = CONCAT('TCH-', LPAD(next_num, 3, '0'));
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 2. teacher_subject_assignments
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_subject_assignments (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    teacher_id      BIGINT UNSIGNED NOT NULL,   -- FK → teacher_profiles.id
    school_id       BIGINT UNSIGNED NOT NULL,
    subject_id      BIGINT UNSIGNED NOT NULL,   -- FK → subjects.id
    class_id        BIGINT UNSIGNED NOT NULL,   -- FK → classes.id
    academic_year   VARCHAR(9)      NOT NULL,   -- e.g. "2024-2025"
    is_primary      BOOLEAN         NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_tsa_teacher  FOREIGN KEY (teacher_id) REFERENCES teacher_profiles(id) ON DELETE CASCADE,
    CONSTRAINT fk_tsa_school   FOREIGN KEY (school_id)  REFERENCES schools(id)          ON DELETE CASCADE,
    CONSTRAINT fk_tsa_subject  FOREIGN KEY (subject_id) REFERENCES subjects(id)         ON DELETE CASCADE,
    CONSTRAINT fk_tsa_class    FOREIGN KEY (class_id)   REFERENCES classes(id)          ON DELETE CASCADE,
    UNIQUE KEY uq_tsa (teacher_id, subject_id, class_id, academic_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 3. teacher_documents
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_documents (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    teacher_id      BIGINT UNSIGNED NOT NULL,
    school_id       BIGINT UNSIGNED NOT NULL,
    document_type   ENUM('cv','diploma','contract','id','other') NOT NULL DEFAULT 'other',
    file_name       VARCHAR(255)    NOT NULL,
    file_url        VARCHAR(2048)   NOT NULL,
    uploaded_at     TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_td_teacher FOREIGN KEY (teacher_id) REFERENCES teacher_profiles(id) ON DELETE CASCADE,
    CONSTRAINT fk_td_school  FOREIGN KEY (school_id)  REFERENCES schools(id)          ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 4. teacher_ratings
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS teacher_ratings (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    teacher_id          BIGINT UNSIGNED NOT NULL,
    school_id           BIGINT UNSIGNED NOT NULL,
    rated_by_student_id BIGINT UNSIGNED NOT NULL,   -- FK → users.id (role=student)
    course_id           BIGINT UNSIGNED NULL,        -- optional LMS course link
    rating              TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment             TEXT            NULL,
    academic_year       VARCHAR(9)      NOT NULL,
    created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_tr_teacher  FOREIGN KEY (teacher_id)          REFERENCES teacher_profiles(id) ON DELETE CASCADE,
    CONSTRAINT fk_tr_school   FOREIGN KEY (school_id)           REFERENCES schools(id)          ON DELETE CASCADE,
    CONSTRAINT fk_tr_student  FOREIGN KEY (rated_by_student_id) REFERENCES users(id)            ON DELETE CASCADE,
    UNIQUE KEY uq_tr (teacher_id, rated_by_student_id, academic_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Indexes for common queries
-- ------------------------------------------------------------
CREATE INDEX idx_tp_school_status   ON teacher_profiles(school_id, status);
CREATE INDEX idx_tsa_teacher_year   ON teacher_subject_assignments(teacher_id, academic_year);
CREATE INDEX idx_tsa_school_year    ON teacher_subject_assignments(school_id, academic_year);
CREATE INDEX idx_tr_teacher_year    ON teacher_ratings(teacher_id, academic_year);
