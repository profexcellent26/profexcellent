-- ============================================================
-- Slice 12 — Admissions Module
-- ============================================================

-- ------------------------------------------------------------
-- 1. academic_years
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS academic_years (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    name                VARCHAR(20) NOT NULL,       -- e.g. 2024-2025
    start_date          DATE NOT NULL,
    end_date            DATE NOT NULL,
    is_current          BOOLEAN NOT NULL DEFAULT FALSE,
    enrollment_open     BOOLEAN NOT NULL DEFAULT FALSE,
    max_capacity        SMALLINT UNSIGNED NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ay_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    UNIQUE KEY uq_ay (school_id, name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2. admission_forms
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admission_forms (
    id                      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id               BIGINT UNSIGNED NOT NULL,
    academic_year_id        BIGINT UNSIGNED NOT NULL,
    application_number      VARCHAR(20) NOT NULL,   -- auto: APP-2024-001
    applicant_first_name    VARCHAR(100) NOT NULL,
    applicant_last_name     VARCHAR(100) NOT NULL,
    gender                  ENUM('male','female','other') NOT NULL DEFAULT 'male',
    date_of_birth           DATE NULL,
    nationality             VARCHAR(80) NULL,
    applying_for_class      VARCHAR(80) NULL,
    previous_school         VARCHAR(200) NULL,
    previous_class          VARCHAR(80) NULL,
    previous_grade_average  DECIMAL(5,2) NULL,
    father_name             VARCHAR(150) NULL,
    father_phone            VARCHAR(30) NULL,
    father_email            VARCHAR(200) NULL,
    father_occupation       VARCHAR(150) NULL,
    mother_name             VARCHAR(150) NULL,
    mother_phone            VARCHAR(30) NULL,
    mother_email            VARCHAR(200) NULL,
    mother_occupation       VARCHAR(150) NULL,
    address                 TEXT NULL,
    city                    VARCHAR(100) NULL,
    medical_notes           TEXT NULL,
    special_needs           TEXT NULL,
    referral_source         ENUM('online','walk-in','referral','social_media') NULL,
    status                  ENUM('submitted','under_review','interview_scheduled',
                                 'accepted','rejected','enrolled','waitlisted')
                                NOT NULL DEFAULT 'submitted',
    submitted_at            TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_af_school FOREIGN KEY (school_id)         REFERENCES schools(id)        ON DELETE CASCADE,
    CONSTRAINT fk_af_year   FOREIGN KEY (academic_year_id)  REFERENCES academic_years(id) ON DELETE CASCADE,
    UNIQUE KEY uq_af_appnum (school_id, application_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DELIMITER $$
CREATE TRIGGER trg_admission_app_number
BEFORE INSERT ON admission_forms
FOR EACH ROW
BEGIN
    DECLARE year_short VARCHAR(4);
    DECLARE next_num   INT;
    IF NEW.application_number IS NULL OR NEW.application_number = '' THEN
        -- Extract first 4 digits of academic year name (e.g. "2024-2025" → "2024")
        SELECT SUBSTRING(ay.name, 1, 4)
          INTO year_short
          FROM academic_years ay
         WHERE ay.id = NEW.academic_year_id
         LIMIT 1;
        SELECT COALESCE(MAX(CAST(SUBSTRING(application_number, -3) AS UNSIGNED)), 0) + 1
          INTO next_num
          FROM admission_forms
         WHERE school_id = NEW.school_id
           AND academic_year_id = NEW.academic_year_id;
        SET NEW.application_number = CONCAT('APP-', year_short, '-', LPAD(next_num, 3, '0'));
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 3. admission_documents
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admission_documents (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    admission_id    BIGINT UNSIGNED NOT NULL,
    school_id       BIGINT UNSIGNED NOT NULL,
    document_type   ENUM('birth_cert','report_card','photo','id','medical','other') NOT NULL,
    file_name       VARCHAR(255) NOT NULL,
    file_url        VARCHAR(2048) NOT NULL,
    uploaded_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ad_admission FOREIGN KEY (admission_id) REFERENCES admission_forms(id) ON DELETE CASCADE,
    CONSTRAINT fk_ad_school    FOREIGN KEY (school_id)    REFERENCES schools(id)         ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 4. admission_interviews
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admission_interviews (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    admission_id        BIGINT UNSIGNED NOT NULL,
    school_id           BIGINT UNSIGNED NOT NULL,
    scheduled_date      DATE NOT NULL,
    scheduled_time      TIME NOT NULL,
    interviewer_id      BIGINT UNSIGNED NULL,
    location            VARCHAR(200) NULL,
    notes               TEXT NULL,
    result              ENUM('pending','passed','failed') NOT NULL DEFAULT 'pending',
    result_notes        TEXT NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ai_admission   FOREIGN KEY (admission_id)  REFERENCES admission_forms(id) ON DELETE CASCADE,
    CONSTRAINT fk_ai_school      FOREIGN KEY (school_id)     REFERENCES schools(id)         ON DELETE CASCADE,
    CONSTRAINT fk_ai_interviewer FOREIGN KEY (interviewer_id) REFERENCES users(id)          ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 5. admission_decisions
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS admission_decisions (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    admission_id        BIGINT UNSIGNED NOT NULL,
    school_id           BIGINT UNSIGNED NOT NULL,
    decision            ENUM('accepted','rejected','waitlisted') NOT NULL,
    decided_by          BIGINT UNSIGNED NULL,
    decision_reason     TEXT NULL,
    decision_date       DATE NOT NULL,
    assigned_class_id   BIGINT UNSIGNED NULL,
    letter_sent         BOOLEAN NOT NULL DEFAULT FALSE,
    enrolled            BOOLEAN NOT NULL DEFAULT FALSE,
    enrolled_at         TIMESTAMP NULL,

    CONSTRAINT fk_adec_admission FOREIGN KEY (admission_id)     REFERENCES admission_forms(id) ON DELETE CASCADE,
    CONSTRAINT fk_adec_school    FOREIGN KEY (school_id)        REFERENCES schools(id)         ON DELETE CASCADE,
    CONSTRAINT fk_adec_admin     FOREIGN KEY (decided_by)       REFERENCES users(id)           ON DELETE SET NULL,
    CONSTRAINT fk_adec_class     FOREIGN KEY (assigned_class_id) REFERENCES classes(id)        ON DELETE SET NULL,
    UNIQUE KEY uq_adec (admission_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 6. enrollment_stats  (view — not a table)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW enrollment_stats AS
SELECT
    af.school_id,
    af.academic_year_id,
    COUNT(*)                                                    AS total_applications,
    SUM(af.status = 'under_review')                             AS under_review,
    SUM(af.status = 'interview_scheduled')                      AS interviews_scheduled,
    SUM(af.status = 'accepted')                                 AS accepted,
    SUM(af.status = 'rejected')                                 AS rejected,
    SUM(af.status = 'enrolled')                                 AS enrolled,
    SUM(af.status = 'waitlisted')                               AS waitlisted
FROM admission_forms af
GROUP BY af.school_id, af.academic_year_id;

-- ------------------------------------------------------------
-- Performance indexes
-- ------------------------------------------------------------
CREATE INDEX idx_af_school_year   ON admission_forms(school_id, academic_year_id);
CREATE INDEX idx_af_status        ON admission_forms(school_id, status);
CREATE INDEX idx_af_submitted     ON admission_forms(school_id, submitted_at);
CREATE INDEX idx_ai_admission     ON admission_interviews(admission_id);
CREATE INDEX idx_adec_admission   ON admission_decisions(admission_id);
