-- ProfExcellent: students, parents, documents, classes (multi-tenant)
-- Engine: MySQL 8+ / MariaDB 10.6+

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS classes (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(191) NOT NULL,
  section VARCHAR(64) NULL,
  grade_level VARCHAR(64) NULL,
  academic_year VARCHAR(32) NOT NULL,
  teacher_id BIGINT UNSIGNED NULL,
  capacity INT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_classes_school_id_id (school_id, id),
  KEY idx_classes_school_year (school_id, academic_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS students (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  school_id BIGINT UNSIGNED NOT NULL,
  class_id BIGINT UNSIGNED NULL,
  first_name VARCHAR(128) NOT NULL,
  last_name VARCHAR(128) NOT NULL,
  gender ENUM('male','female') NOT NULL DEFAULT 'male',
  date_of_birth DATE NULL,
  photo_url VARCHAR(512) NULL,
  address TEXT NULL,
  enrollment_date DATE NULL,
  status ENUM('active','inactive','graduated') NOT NULL DEFAULT 'active',
  medical_notes TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_students_school_id_id (school_id, id),
  KEY idx_students_school_class (school_id, class_id),
  KEY idx_students_school_status (school_id, status),
  CONSTRAINT fk_students_class FOREIGN KEY (school_id, class_id)
    REFERENCES classes (school_id, id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS student_parents (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  father_name VARCHAR(191) NULL,
  mother_name VARCHAR(191) NULL,
  phone_primary VARCHAR(32) NULL,
  phone_secondary VARCHAR(32) NULL,
  email VARCHAR(191) NULL,
  address TEXT NULL,
  occupation VARCHAR(191) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_student_parents_school_id_id (school_id, id),
  KEY idx_student_parents_student (school_id, student_id),
  CONSTRAINT fk_student_parents_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS student_documents (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id BIGINT UNSIGNED NOT NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  document_type ENUM('birth_cert','id','photo','other') NOT NULL DEFAULT 'other',
  file_name VARCHAR(255) NOT NULL,
  file_url VARCHAR(1024) NOT NULL,
  uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (school_id, id),
  UNIQUE KEY uq_student_documents_school_id_id (school_id, id),
  KEY idx_student_documents_student (school_id, student_id),
  CONSTRAINT fk_student_documents_student FOREIGN KEY (school_id, student_id)
    REFERENCES students (school_id, id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
