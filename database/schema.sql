-- =============================================================================
-- HargaPantau - Skema Database MySQL 8 (InnoDB, utf8mb4_unicode_ci)
-- Rujukan: docs/PRD.md (Versi 1.2) & .agent/rules/hargapantau.md
-- =============================================================================

CREATE DATABASE IF NOT EXISTS `hargapantau`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `hargapantau`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `reference_prices`;
DROP TABLE IF EXISTS `price_reports`;
DROP TABLE IF EXISTS `markets`;
DROP TABLE IF EXISTS `commodities`;
DROP TABLE IF EXISTS `users`;

SET FOREIGN_KEY_CHECKS = 1;

-- -----------------------------------------------------------------------------
-- 1. Tabel users (Pengguna: warga & admin)
-- -----------------------------------------------------------------------------
CREATE TABLE `users` (
  `id`            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama`          VARCHAR(100) NOT NULL,
  `email`         VARCHAR(150) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `role`          ENUM('warga', 'admin') NOT NULL DEFAULT 'warga',
  `created_at`    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 2. Tabel commodities (Master Komoditas)
-- -----------------------------------------------------------------------------
CREATE TABLE `commodities` (
  `id`          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama`        VARCHAR(100) NOT NULL,
  `satuan_baku` ENUM('kg', 'liter') NOT NULL,
  `is_active`   TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_commodities_nama` (`nama`),
  INDEX `idx_commodities_active` (`is_active`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 3. Tabel markets (Master Pasar, Warung Generik, & Swalayan - 6 Wilayah Baku)
-- -----------------------------------------------------------------------------
CREATE TABLE `markets` (
  `id`           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nama`         VARCHAR(150) NOT NULL,
  `wilayah`      ENUM(
                   'Surabaya Pusat',
                   'Surabaya Timur',
                   'Surabaya Barat',
                   'Surabaya Utara',
                   'Surabaya Selatan',
                   'Sidoarjo'
                 ) NOT NULL,
  `jenis_tempat` ENUM('pasar_tradisional', 'warung', 'swalayan') NOT NULL,
  `is_active`    TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_markets_nama_wilayah` (`nama`, `wilayah`),
  INDEX `idx_markets_wilayah_jenis` (`wilayah`, `jenis_tempat`),
  INDEX `idx_markets_active_wilayah` (`is_active`, `wilayah`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 4. Tabel price_reports (Laporan Harga Warga & Data Sintetis)
-- -----------------------------------------------------------------------------
CREATE TABLE `price_reports` (
  `id`                      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id`                 INT UNSIGNED NOT NULL,
  `commodity_id`            INT UNSIGNED NOT NULL,
  `market_id`               INT UNSIGNED NOT NULL,
  `harga_input`             DECIMAL(12, 2) NOT NULL,
  `satuan_input`            VARCHAR(20) NOT NULL,
  `harga`                   DECIMAL(12, 2) NOT NULL,
  `tanggal_amati`           DATE NOT NULL,
  `status`                  ENUM('valid', 'flagged', 'approved', 'rejected') NOT NULL DEFAULT 'valid',
  `flag_reason`             VARCHAR(255) NULL DEFAULT NULL,
  `is_synthetic`            TINYINT(1) NOT NULL DEFAULT 0,
  `is_anomaly_ground_truth` TINYINT(1) NOT NULL DEFAULT 0,
  `reviewed_by`             INT UNSIGNED NULL DEFAULT NULL,
  `created_at`              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_reports_harga_input` CHECK (`harga_input` > 0),
  CONSTRAINT `chk_reports_harga`       CHECK (`harga` > 0),
  CONSTRAINT `fk_reports_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_reports_commodity`
    FOREIGN KEY (`commodity_id`) REFERENCES `commodities` (`id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_reports_market`
    FOREIGN KEY (`market_id`) REFERENCES `markets` (`id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_reports_reviewer`
    FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`)
    ON DELETE SET NULL ON UPDATE CASCADE,
  INDEX `idx_reports_lookup`    (`commodity_id`, `market_id`, `tanggal_amati`, `status`),
  INDEX `idx_reports_status`    (`status`),
  INDEX `idx_reports_user_day`  (`user_id`, `commodity_id`, `created_at`),
  INDEX `idx_reports_synthetic` (`is_synthetic`, `is_anomaly_ground_truth`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 5. Tabel reference_prices (Data Referensi Resmi PIHPS Bank Indonesia)
-- -----------------------------------------------------------------------------
CREATE TABLE `reference_prices` (
  `id`           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `commodity_id` INT UNSIGNED NOT NULL,
  `wilayah`      ENUM(
                   'Surabaya Pusat',
                   'Surabaya Timur',
                   'Surabaya Barat',
                   'Surabaya Utara',
                   'Surabaya Selatan',
                   'Sidoarjo'
                 ) NOT NULL,
  `tanggal`      DATE NOT NULL,
  `harga_pihps`  DECIMAL(12, 2) NOT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_ref_harga_pihps` CHECK (`harga_pihps` > 0),
  CONSTRAINT `fk_ref_commodity`
    FOREIGN KEY (`commodity_id`) REFERENCES `commodities` (`id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  UNIQUE KEY `uq_ref_commodity_wilayah_tanggal` (`commodity_id`, `wilayah`, `tanggal`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci;
