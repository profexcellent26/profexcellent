-- ============================================================
-- Slice 15 — Inventory Management
-- ============================================================

-- ------------------------------------------------------------
-- 1. asset_categories
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS asset_categories (
    id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id   BIGINT UNSIGNED NOT NULL,
    name        VARCHAR(100) NOT NULL,
    icon        VARCHAR(50) NULL DEFAULT 'inventory_2',
    color_hex   VARCHAR(7) NOT NULL DEFAULT '#607D8B',
    description TEXT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ac_school FOREIGN KEY (school_id) REFERENCES schools(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2. assets
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS assets (
    id                      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id               BIGINT UNSIGNED NOT NULL,
    category_id             BIGINT UNSIGNED NULL,
    name                    VARCHAR(255) NOT NULL,
    description             TEXT NULL,
    asset_code              VARCHAR(20) NULL,
    brand                   VARCHAR(100) NULL,
    model                   VARCHAR(100) NULL,
    serial_number           VARCHAR(100) NULL,
    purchase_date           DATE NULL,
    purchase_price          DECIMAL(12,2) NULL,
    current_value           DECIMAL(12,2) NULL,
    supplier                VARCHAR(200) NULL,
    location_room           VARCHAR(100) NULL,
    location_building       VARCHAR(100) NULL,
    assigned_to_user_id     BIGINT UNSIGNED NULL,
    assigned_to_room        VARCHAR(100) NULL,
    condition               ENUM('excellent','good','fair','needs_repair','damaged','disposed') NOT NULL DEFAULT 'good',
    status                  ENUM('available','in_use','under_maintenance','disposed') NOT NULL DEFAULT 'available',
    warranty_expires_at     DATE NULL,
    photo_url               VARCHAR(2048) NULL,
    qr_code                 VARCHAR(100) NULL,
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_a_school    FOREIGN KEY (school_id)            REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_a_category  FOREIGN KEY (category_id)          REFERENCES asset_categories(id) ON DELETE SET NULL,
    CONSTRAINT fk_a_user      FOREIGN KEY (assigned_to_user_id)  REFERENCES users(id) ON DELETE SET NULL,
    UNIQUE KEY uq_asset_code (school_id, asset_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DELIMITER $$
CREATE TRIGGER trg_asset_code
BEFORE INSERT ON assets
FOR EACH ROW
BEGIN
    DECLARE next_num INT;
    IF NEW.asset_code IS NULL OR NEW.asset_code = '' THEN
        SELECT COALESCE(MAX(CAST(SUBSTRING(asset_code, 5) AS UNSIGNED)), 0) + 1
          INTO next_num
          FROM assets
         WHERE school_id = NEW.school_id;
        SET NEW.asset_code = CONCAT('AST-', LPAD(next_num, 3, '0'));
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 3. stock_items
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS stock_items (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    category_id         BIGINT UNSIGNED NULL,
    name                VARCHAR(255) NOT NULL,
    description         TEXT NULL,
    item_code           VARCHAR(20) NULL,
    unit                ENUM('piece','box','ream','litre','kg','other') NOT NULL DEFAULT 'piece',
    current_quantity    DECIMAL(10,2) NOT NULL DEFAULT 0,
    minimum_quantity    DECIMAL(10,2) NOT NULL DEFAULT 0,
    reorder_quantity    DECIMAL(10,2) NOT NULL DEFAULT 0,
    unit_price          DECIMAL(10,2) NULL,
    supplier            VARCHAR(200) NULL,
    location_shelf      VARCHAR(100) NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_si_school   FOREIGN KEY (school_id)   REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_si_category FOREIGN KEY (category_id) REFERENCES asset_categories(id) ON DELETE SET NULL,
    UNIQUE KEY uq_item_code (school_id, item_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

DELIMITER $$
CREATE TRIGGER trg_item_code
BEFORE INSERT ON stock_items
FOR EACH ROW
BEGIN
    DECLARE next_num INT;
    IF NEW.item_code IS NULL OR NEW.item_code = '' THEN
        SELECT COALESCE(MAX(CAST(SUBSTRING(item_code, 5) AS UNSIGNED)), 0) + 1
          INTO next_num
          FROM stock_items
         WHERE school_id = NEW.school_id;
        SET NEW.item_code = CONCAT('STK-', LPAD(next_num, 3, '0'));
    END IF;
END$$
DELIMITER ;

-- ------------------------------------------------------------
-- 4. stock_transactions
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS stock_transactions (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    stock_item_id       BIGINT UNSIGNED NOT NULL,
    type                ENUM('in','out','adjustment','return') NOT NULL,
    quantity            DECIMAL(10,2) NOT NULL,
    quantity_before     DECIMAL(10,2) NOT NULL,
    quantity_after      DECIMAL(10,2) NOT NULL,
    reason              VARCHAR(255) NULL,
    reference_number    VARCHAR(100) NULL,
    performed_by        BIGINT UNSIGNED NULL,
    transaction_date    DATE NOT NULL DEFAULT (CURRENT_DATE),
    notes               TEXT NULL,
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_st_school FOREIGN KEY (school_id)   REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_st_item   FOREIGN KEY (stock_item_id) REFERENCES stock_items(id) ON DELETE CASCADE,
    CONSTRAINT fk_st_user   FOREIGN KEY (performed_by)  REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 5. maintenance_requests
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS maintenance_requests (
    id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    school_id           BIGINT UNSIGNED NOT NULL,
    asset_id            BIGINT UNSIGNED NOT NULL,
    requested_by        BIGINT UNSIGNED NULL,
    issue_description   TEXT NOT NULL,
    priority            ENUM('low','medium','high','critical') NOT NULL DEFAULT 'medium',
    status              ENUM('pending','in_progress','completed','cancelled') NOT NULL DEFAULT 'pending',
    assigned_to         VARCHAR(200) NULL,
    estimated_cost      DECIMAL(10,2) NULL,
    actual_cost         DECIMAL(10,2) NULL,
    resolution_notes    TEXT NULL,
    requested_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at         DATETIME NULL,
    CONSTRAINT fk_mr_school FOREIGN KEY (school_id)   REFERENCES schools(id) ON DELETE CASCADE,
    CONSTRAINT fk_mr_asset  FOREIGN KEY (asset_id)    REFERENCES assets(id) ON DELETE CASCADE,
    CONSTRAINT fk_mr_user   FOREIGN KEY (requested_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- Indexes
-- ------------------------------------------------------------
CREATE INDEX idx_assets_school_status    ON assets(school_id, status);
CREATE INDEX idx_assets_school_condition ON assets(school_id, condition);
CREATE INDEX idx_stock_school_qty        ON stock_items(school_id, current_quantity);
CREATE INDEX idx_st_item                 ON stock_transactions(school_id, stock_item_id);
CREATE INDEX idx_mr_school_status        ON maintenance_requests(school_id, status);
CREATE INDEX idx_mr_asset                ON maintenance_requests(school_id, asset_id);
