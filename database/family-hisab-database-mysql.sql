-- ============================================================
-- Family Hisab App - Database Schema (MySQL 8)
-- Import: phpMyAdmin / MySQL Workbench e database baniye import koro.
-- Laravel diye chalale migration file-i jothesto:
--   backend/database/migrations/2026_01_01_000001_create_family_tables.php
-- Money rule: sob amount integer paisa (amount_paisa). Float na.
-- ============================================================

SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  email_verified_at TIMESTAMP NULL,
  password VARCHAR(255) NOT NULL,
  remember_token VARCHAR(100) NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS password_reset_tokens (
  email VARCHAR(255) PRIMARY KEY,
  token VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sessions (
  id VARCHAR(255) PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,
  ip_address VARCHAR(45) NULL,
  user_agent TEXT NULL,
  payload LONGTEXT NOT NULL,
  last_activity INT NOT NULL,
  INDEX idx_sessions_user (user_id),
  INDEX idx_sessions_activity (last_activity)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS personal_access_tokens (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tokenable_type VARCHAR(255) NOT NULL,
  tokenable_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(255) NOT NULL,
  token VARCHAR(64) NOT NULL UNIQUE,
  abilities TEXT NULL,
  last_used_at TIMESTAMP NULL,
  expires_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  INDEX idx_pat_tokenable (tokenable_type, tokenable_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS cache (
  `key` VARCHAR(255) PRIMARY KEY,
  value MEDIUMTEXT NOT NULL,
  expiration INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS jobs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  queue VARCHAR(255) NOT NULL,
  payload LONGTEXT NOT NULL,
  attempts TINYINT UNSIGNED NOT NULL,
  reserved_at INT UNSIGNED NULL,
  available_at INT UNSIGNED NOT NULL,
  created_at INT UNSIGNED NOT NULL,
  INDEX idx_jobs_queue (queue)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS failed_jobs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  uuid VARCHAR(255) NOT NULL UNIQUE,
  connection TEXT NOT NULL,
  queue TEXT NOT NULL,
  payload LONGTEXT NOT NULL,
  exception LONGTEXT NOT NULL,
  failed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ================= Family core tables =================

CREATE TABLE IF NOT EXISTS families (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  currency VARCHAR(3) NOT NULL DEFAULT 'BDT',
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS family_members (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NULL,
  display_name VARCHAR(255) NOT NULL,             -- registration er naam, etai show korbe
  relation VARCHAR(30) NOT NULL,                  -- father|mother|husband|wife|son|daughter|brother|sister|other
  custom_relation VARCHAR(255) NULL,
  is_earning TINYINT(1) NOT NULL DEFAULT 1,        -- income kore ki na
  funded_by_member_id BIGINT UNSIGNED NULL,       -- income na korle kar taka theke khoroch chole
  status VARCHAR(20) NOT NULL DEFAULT 'pending',  -- pending|active|rejected|left
  joined_at TIMESTAMP NULL,
  left_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  INDEX idx_members_status (status),
  INDEX idx_members_family_status (family_id, status),
  CONSTRAINT fk_members_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_members_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_members_funded_by FOREIGN KEY (funded_by_member_id) REFERENCES family_members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS family_invites (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  created_by_member_id BIGINT UNSIGNED NOT NULL,
  code_hash VARCHAR(64) NOT NULL UNIQUE,          -- sha256 hash, ashol code store hoy na
  expires_at TIMESTAMP NOT NULL,
  used_at TIMESTAMP NULL,
  used_by_member_id BIGINT UNSIGNED NULL,
  revoked_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  CONSTRAINT fk_invites_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_invites_creator FOREIGN KEY (created_by_member_id) REFERENCES family_members(id) ON DELETE CASCADE,
  CONSTRAINT fk_invites_used_by FOREIGN KEY (used_by_member_id) REFERENCES family_members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS accounts (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  owner_member_id BIGINT UNSIGNED NULL,
  name VARCHAR(255) NOT NULL,                     -- jemon: Husband Bank, Wife bKash, Cash
  type VARCHAR(20) NOT NULL,                      -- bank|bkash|nagad|cash|card
  opening_balance_paisa BIGINT NOT NULL DEFAULT 0,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  CONSTRAINT fk_accounts_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_accounts_owner FOREIGN KEY (owner_member_id) REFERENCES family_members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS categories (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NULL,                 -- NULL = system default category
  name VARCHAR(255) NOT NULL,
  name_bn VARCHAR(255) NULL,
  icon VARCHAR(255) NULL,
  is_system TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  INDEX idx_categories_family (family_id),
  CONSTRAINT fk_categories_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  client_uuid VARCHAR(64) NOT NULL,               -- double entry atkate app theke asha unique id
  type VARCHAR(20) NOT NULL,                      -- income|expense|transfer|savings|adjustment
  amount_paisa BIGINT NOT NULL,                   -- integer paisa; adjustment e signed hote pare
  category_id BIGINT UNSIGNED NULL,
  account_id BIGINT UNSIGNED NULL,
  from_account_id BIGINT UNSIGNED NULL,
  to_account_id BIGINT UNSIGNED NULL,
  spent_by_member_id BIGINT UNSIGNED NULL,        -- ke khoroch korlo
  funded_by_member_id BIGINT UNSIGNED NULL,       -- kar taka theke gelo
  created_by_member_id BIGINT UNSIGNED NULL,      -- ke entry dilo
  payee VARCHAR(255) NULL,                        -- kothay / kake dilo
  source VARCHAR(30) NULL,                        -- salary|bonus|extra|other
  note VARCHAR(255) NULL,                         -- ki jonno
  scope VARCHAR(20) NOT NULL DEFAULT 'shared',    -- shared|personal
  transaction_date DATE NOT NULL,
  deleted_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_tx_family_client (family_id, client_uuid),
  INDEX idx_tx_type (type),
  INDEX idx_tx_date (transaction_date),
  INDEX idx_tx_family_date (family_id, transaction_date),
  CONSTRAINT fk_tx_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_tx_category FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_from_account FOREIGN KEY (from_account_id) REFERENCES accounts(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_to_account FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_spent_by FOREIGN KEY (spent_by_member_id) REFERENCES family_members(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_funded_by FOREIGN KEY (funded_by_member_id) REFERENCES family_members(id) ON DELETE SET NULL,
  CONSTRAINT fk_tx_created_by FOREIGN KEY (created_by_member_id) REFERENCES family_members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS budgets (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NOT NULL,
  monthly_limit_paisa BIGINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY uq_budget_family_category (family_id, category_id),
  CONSTRAINT fk_budgets_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_budgets_category FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS reminders (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(255) NOT NULL,                    -- Basa bhara, Bill, EMI, DPS...
  amount_paisa BIGINT UNSIGNED NULL,
  category_id BIGINT UNSIGNED NULL,
  due_day TINYINT UNSIGNED NOT NULL,              -- 1-31, proti month e
  remind_days_before TINYINT UNSIGNED NOT NULL DEFAULT 2,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  last_paid_for DATE NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  CONSTRAINT fk_reminders_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
  CONSTRAINT fk_reminders_category FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS audit_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  family_id BIGINT UNSIGNED NULL,
  actor_member_id BIGINT UNSIGNED NULL,
  action VARCHAR(60) NOT NULL,
  subject_type VARCHAR(255) NULL,
  subject_id BIGINT UNSIGNED NULL,
  meta JSON NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  INDEX idx_audit_action (action),
  CONSTRAINT fk_audit_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE SET NULL,
  CONSTRAINT fk_audit_actor FOREIGN KEY (actor_member_id) REFERENCES family_members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;

-- ================= Default categories =================
INSERT INTO categories (family_id, name, name_bn, icon, is_system, created_at, updated_at) VALUES
(NULL, 'Basa Bhara', 'বাসা ভাড়া', 'home', 1, NOW(), NOW()),
(NULL, 'Bazar', 'বাজার', 'shopping-basket', 1, NOW(), NOW()),
(NULL, 'Bill', 'বিল', 'receipt', 1, NOW(), NOW()),
(NULL, 'Transport', 'যাতায়াত', 'bus', 1, NOW(), NOW()),
(NULL, 'Bahire Khawa', 'বাইরে খাওয়া', 'utensils', 1, NOW(), NOW()),
(NULL, 'Shopping', 'কেনাকাটা', 'bag', 1, NOW(), NOW()),
(NULL, 'Family te Pathano', 'পরিবারে পাঠানো', 'send', 1, NOW(), NOW()),
(NULL, 'Medicine/Doctor', 'ওষুধ/ডাক্তার', 'heart', 1, NOW(), NOW()),
(NULL, 'EMI/Loan', 'কিস্তি/ঋণ', 'credit-card', 1, NOW(), NOW()),
(NULL, 'Savings/DPS', 'সঞ্চয়/DPS', 'piggy-bank', 1, NOW(), NOW()),
(NULL, 'Personal', 'ব্যক্তিগত', 'user', 1, NOW(), NOW()),
(NULL, 'Gift', 'উপহার', 'gift', 1, NOW(), NOW()),
(NULL, 'Other', 'অন্যান্য', 'dots', 1, NOW(), NOW());
