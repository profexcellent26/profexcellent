-- ============================================================
-- Slice 13 — Library Management
-- ============================================================

-- ------------------------------------------------------------
-- 1. book_categories
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS book_categories (
    id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id   BIGINT UNSIGNED NOT NULL,
    name        VARCHAR(100) NOT NULL,
    color_hex   VARCHAR(7) NOT NULL DEFAULT '#4CAF50',
    description TEXT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_bc_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2. books
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS books (
    id                BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id         BIGINT UNSIGNED NOT NULL,
    category_id       BIGINT UNSIGNED NULL,
    title             VARCHAR(300) NOT NULL,
    author            VARCHAR(200) NULL,
    publisher         VARCHAR(200) NULL,
    isbn              VARCHAR(20) NULL,
    edition           VARCHAR(50) NULL,
    publication_year  SMALLINT UNSIGNED NULL,
    total_copies      SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    available_copies  SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    description       TEXT NULL,
    cover_url         VARCHAR(2048) NULL,
    language          ENUM('fr','en','ar','other') NOT NULL DEFAULT 'fr',
    location_shelf    VARCHAR(100) NULL,
    qr_code           VARCHAR(100) NULL,
    is_digital        BOOLEAN NOT NULL DEFAULT FALSE,
    digital_url       VARCHAR(2048) NULL,
    status            ENUM('available','all_issued','discontinued') NOT NULL DEFAULT 'available',
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_b_school    FOREIGN KEY (school_id)   REFERENCES schools(id)          ON DELETE CASCADE,
    CONSTRAINT fk_b_category  FOREIGN KEY (category_id) REFERENCES book_categories(id)  ON DELETE SET NULL,
    UNIQUE KEY uq_book_isbn (school_id, isbn)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 3. book_issues
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS book_issues (
    id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id       BIGINT UNSIGNED NOT NULL,
    book_id         BIGINT UNSIGNED NOT NULL,
    borrower_id     BIGINT UNSIGNED NOT NULL,
    borrower_type   ENUM('student','staff') NOT NULL,
    issue_date      DATE NOT NULL,
    due_date        DATE NOT NULL,
    return_date     DATE NULL,
    status          ENUM('issued','returned','overdue','lost') NOT NULL DEFAULT 'issued',
    issued_by       BIGINT UNSIGNED NULL,
    returned_to     BIGINT UNSIGNED NULL,
    fine_amount     DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    fine_paid       BOOLEAN NOT NULL DEFAULT FALSE,
    notes           TEXT NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_bi_school      FOREIGN KEY (school_id)   REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_bi_book        FOREIGN KEY (book_id)     REFERENCES books(id)   ON DELETE CASCADE,
    CONSTRAINT fk_bi_issued_by   FOREIGN KEY (issued_by)   REFERENCES users(id)   ON DELETE SET NULL,
    CONSTRAINT fk_bi_returned_to FOREIGN KEY (returned_to) REFERENCES users(id)   ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 4. library_settings
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS library_settings (
    id                      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id               BIGINT UNSIGNED NOT NULL,
    max_books_per_student   TINYINT UNSIGNED NOT NULL DEFAULT 2,
    max_books_per_staff     TINYINT UNSIGNED NOT NULL DEFAULT 5,
    loan_duration_days      TINYINT UNSIGNED NOT NULL DEFAULT 14,
    fine_per_day            DECIMAL(6,2) NOT NULL DEFAULT 1.00,
    fine_currency           ENUM('MAD','EUR','USD') NOT NULL DEFAULT 'MAD',
    reminder_days_before    TINYINT UNSIGNED NOT NULL DEFAULT 2,
    updated_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_ls_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE,
    UNIQUE KEY uq_ls_school (school_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Performance indexes
-- ------------------------------------------------------------
CREATE INDEX idx_books_school_status   ON books(school_id, status);
CREATE INDEX idx_books_isbn            ON books(school_id, isbn);
CREATE INDEX idx_bi_school_status      ON book_issues(school_id, status);
CREATE INDEX idx_bi_borrower           ON book_issues(school_id, borrower_id, borrower_type);
CREATE INDEX idx_bi_due                ON book_issues(school_id, due_date, status);
