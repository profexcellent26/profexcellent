-- ============================================================
-- Slice 11 — Staff / HR / Payroll
-- ============================================================

-- ------------------------------------------------------------
-- 1. staff_profiles  (non-teaching staff)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS staff_profiles (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id         BIGINT UNSIGNED NOT NULL,
    school_id       BIGINT UNSIGNED NOT NULL,
    employee_id     VARCHAR(20)     NOT NULL,          -- auto: STF-001
    department      ENUM('administration','accounting','maintenance',
                         'security','canteen','other') NOT NULL DEFAULT 'administration',
    job_title       VARCHAR(150)    NULL,
    phone           VARCHAR(30)     NULL,
    address         TEXT            NULL,
    join_date       DATE            NULL,
    contract_type   ENUM('permanent','contract','part_time') NOT NULL DEFAULT 'permanent',
    status          ENUM('active','inactive','on_leave')     NOT NULL DEFAULT 'active',
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_sp_user   FOREIGN KEY (user_id)   REFERENCES users(id)   ON DELETE CASCADE,
    CONSTRAINT fk_sp_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    UNIQUE KEY uq_sp_employee (school_id, employee_id),
    UNIQUE KEY uq_sp_user    (school_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DELIMITER $$
CREATE TRIGGER trg_staff_employee_id
BEFORE INSERT ON staff_profiles
FOR EACH ROW
BEGIN
    DECLARE next_num INT;
    IF NEW.employee_id IS NULL OR NEW.employee_id = '' THEN
        SELECT COALESCE(MAX(CAST(SUBSTRING(employee_id, 5) AS UNSIGNED)), 0) + 1
          INTO next_num
          FROM staff_profiles
         WHERE school_id = NEW.school_id;
        SET NEW.employee_id = CONCAT('STF-', LPAD(next_num, 3, '0'));
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 2. staff_attendance  (covers teachers + staff)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS staff_attendance (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    employee_id     BIGINT UNSIGNED NOT NULL,        -- FK → users.id
    employee_type   ENUM('teacher','staff') NOT NULL,
    date            DATE            NOT NULL,
    check_in_time   TIME            NULL,
    check_out_time  TIME            NULL,
    status          ENUM('present','absent','late',
                         'half_day','on_leave') NOT NULL DEFAULT 'present',
    marked_by       BIGINT UNSIGNED NULL,             -- admin user_id
    notes           TEXT            NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_sa_school FOREIGN KEY (school_id)  REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_sa_emp    FOREIGN KEY (employee_id) REFERENCES users(id)   ON DELETE CASCADE,
    UNIQUE KEY uq_sa (school_id, employee_id, date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 3. leave_types
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS leave_types (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    name                ENUM('annual','sick','maternity','paternity',
                             'emergency','unpaid') NOT NULL,
    days_per_year       TINYINT UNSIGNED NOT NULL DEFAULT 0,
    carry_forward       BOOLEAN NOT NULL DEFAULT FALSE,
    requires_approval   BOOLEAN NOT NULL DEFAULT TRUE,
    color_hex           VARCHAR(7) NOT NULL DEFAULT '#4F46E5',

    CONSTRAINT fk_lt_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    UNIQUE KEY uq_lt (school_id, name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 4. leave_requests
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS leave_requests (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    employee_id         BIGINT UNSIGNED NOT NULL,
    employee_type       ENUM('teacher','staff') NOT NULL,
    leave_type_id       BIGINT UNSIGNED NOT NULL,
    start_date          DATE NOT NULL,
    end_date            DATE NOT NULL,
    total_days          DECIMAL(5,1) NOT NULL DEFAULT 1,
    reason              TEXT NULL,
    supporting_doc_url  VARCHAR(2048) NULL,
    status              ENUM('pending','approved','rejected','cancelled')
                            NOT NULL DEFAULT 'pending',
    reviewed_by         BIGINT UNSIGNED NULL,
    review_note         TEXT NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_lr_school  FOREIGN KEY (school_id)     REFERENCES schools(id)      ON DELETE CASCADE,
    CONSTRAINT fk_lr_emp     FOREIGN KEY (employee_id)   REFERENCES users(id)        ON DELETE CASCADE,
    CONSTRAINT fk_lr_type    FOREIGN KEY (leave_type_id) REFERENCES leave_types(id)  ON DELETE CASCADE,
    CONSTRAINT fk_lr_review  FOREIGN KEY (reviewed_by)   REFERENCES users(id)        ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 5. leave_balances
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS leave_balances (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    employee_id     BIGINT UNSIGNED NOT NULL,
    leave_type_id   BIGINT UNSIGNED NOT NULL,
    academic_year   VARCHAR(9) NOT NULL,
    entitled_days   DECIMAL(5,1) NOT NULL DEFAULT 0,
    used_days       DECIMAL(5,1) NOT NULL DEFAULT 0,
    remaining_days  DECIMAL(5,1) GENERATED ALWAYS AS (entitled_days - used_days) STORED,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_lb_school FOREIGN KEY (school_id)     REFERENCES schools(id)     ON DELETE CASCADE,
    CONSTRAINT fk_lb_emp    FOREIGN KEY (employee_id)   REFERENCES users(id)       ON DELETE CASCADE,
    CONSTRAINT fk_lb_type   FOREIGN KEY (leave_type_id) REFERENCES leave_types(id) ON DELETE CASCADE,
    UNIQUE KEY uq_lb (school_id, employee_id, leave_type_id, academic_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 6. salary_structures
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS salary_structures (
    id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id   BIGINT UNSIGNED NOT NULL,
    name        VARCHAR(150) NOT NULL,
    description TEXT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ss_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 7. salary_components
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS salary_components (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    structure_id        BIGINT UNSIGNED NOT NULL,
    school_id           BIGINT UNSIGNED NOT NULL,
    name                VARCHAR(150) NOT NULL,
    type                ENUM('earning','deduction') NOT NULL,
    calculation_type    ENUM('fixed','percentage') NOT NULL DEFAULT 'fixed',
    value               DECIMAL(12,2) NOT NULL DEFAULT 0,
    is_taxable          BOOLEAN NOT NULL DEFAULT FALSE,
    sort_order          SMALLINT UNSIGNED NOT NULL DEFAULT 0,

    CONSTRAINT fk_sc_structure FOREIGN KEY (structure_id) REFERENCES salary_structures(id) ON DELETE CASCADE,
    CONSTRAINT fk_sc_school    FOREIGN KEY (school_id)    REFERENCES schools(id)           ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 8. employee_salary_assignments
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS employee_salary_assignments (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    employee_id     BIGINT UNSIGNED NOT NULL,
    employee_type   ENUM('teacher','staff') NOT NULL,
    structure_id    BIGINT UNSIGNED NOT NULL,
    base_salary     DECIMAL(12,2) NOT NULL,
    effective_from  DATE NOT NULL,
    effective_to    DATE NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_esa_school     FOREIGN KEY (school_id)   REFERENCES schools(id)           ON DELETE CASCADE,
    CONSTRAINT fk_esa_emp        FOREIGN KEY (employee_id) REFERENCES users(id)             ON DELETE CASCADE,
    CONSTRAINT fk_esa_structure  FOREIGN KEY (structure_id) REFERENCES salary_structures(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 9. payroll_runs
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS payroll_runs (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    month               TINYINT UNSIGNED NOT NULL CHECK (month BETWEEN 1 AND 12),
    year                SMALLINT UNSIGNED NOT NULL,
    status              ENUM('draft','approved','paid') NOT NULL DEFAULT 'draft',
    total_gross         DECIMAL(14,2) NOT NULL DEFAULT 0,
    total_deductions    DECIMAL(14,2) NOT NULL DEFAULT 0,
    total_net           DECIMAL(14,2) NOT NULL DEFAULT 0,
    run_by              BIGINT UNSIGNED NULL,
    approved_by         BIGINT UNSIGNED NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    approved_at         TIMESTAMP NULL,

    CONSTRAINT fk_pr_school      FOREIGN KEY (school_id)  REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_pr_run_by      FOREIGN KEY (run_by)     REFERENCES users(id)   ON DELETE SET NULL,
    CONSTRAINT fk_pr_approved_by FOREIGN KEY (approved_by) REFERENCES users(id)  ON DELETE SET NULL,
    UNIQUE KEY uq_pr (school_id, month, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 10. payslips
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS payslips (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    payroll_run_id      BIGINT UNSIGNED NOT NULL,
    school_id           BIGINT UNSIGNED NOT NULL,
    employee_id         BIGINT UNSIGNED NOT NULL,
    employee_type       ENUM('teacher','staff') NOT NULL,
    employee_name       VARCHAR(200) NOT NULL,
    employee_id_code    VARCHAR(20)  NOT NULL,
    job_title           VARCHAR(150) NULL,
    department          VARCHAR(100) NULL,
    working_days        TINYINT UNSIGNED NOT NULL DEFAULT 0,
    present_days        TINYINT UNSIGNED NOT NULL DEFAULT 0,
    absent_days         TINYINT UNSIGNED NOT NULL DEFAULT 0,
    leave_days          TINYINT UNSIGNED NOT NULL DEFAULT 0,
    gross_salary        DECIMAL(14,2) NOT NULL DEFAULT 0,
    total_deductions    DECIMAL(14,2) NOT NULL DEFAULT 0,
    net_salary          DECIMAL(14,2) NOT NULL DEFAULT 0,
    components_json     JSON NOT NULL,   -- snapshot of components at time of run
    status              ENUM('generated','sent') NOT NULL DEFAULT 'generated',
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ps_run    FOREIGN KEY (payroll_run_id) REFERENCES payroll_runs(id) ON DELETE CASCADE,
    CONSTRAINT fk_ps_school FOREIGN KEY (school_id)      REFERENCES schools(id)      ON DELETE CASCADE,
    CONSTRAINT fk_ps_emp    FOREIGN KEY (employee_id)    REFERENCES users(id)         ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Performance indexes
-- ------------------------------------------------------------
CREATE INDEX idx_sa_school_date     ON staff_attendance(school_id, date);
CREATE INDEX idx_sa_emp_date        ON staff_attendance(employee_id, date);
CREATE INDEX idx_lr_school_status   ON leave_requests(school_id, status);
CREATE INDEX idx_lr_emp             ON leave_requests(employee_id);
CREATE INDEX idx_pr_school_month    ON payroll_runs(school_id, year, month);
CREATE INDEX idx_ps_run             ON payslips(payroll_run_id);
CREATE INDEX idx_ps_emp             ON payslips(employee_id);
