-- =============================================================================
-- HargaPantau - Data Awal (Seed) MySQL 8
-- Jalankan setelah database/schema.sql diimpor pada database `hargapantau`.
-- =============================================================================

USE `hargapantau`;

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 1. Akun Awal (bcrypt cost 12, kompatibel dengan FastAPI bcrypt/passlib)
--    - Admin : admin@hargapantau.id / admin123
--    - Warga : warga@hargapantau.id / warga123
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO `users` (`nama`, `email`, `password_hash`, `role`) VALUES
  ('Administrator HargaPantau', 'admin@hargapantau.id', '$2b$12$6ZDQJ/sZs7esPU6LcrXAOO50FKyoCdr4GH8jzPqpP1GFzcOZx0RjS', 'admin'),
  ('Warga Uji HargaPantau',     'warga@hargapantau.id', '$2b$12$4mOmW2RS0Srrm4lx2ZgP.ulJ/xZN8UBz30PHv2hAZ1UubpmHUmd/K', 'warga');

-- -----------------------------------------------------------------------------
-- 2. Master Komoditas (5 Komoditas Utama + 1 Komoditas Cadangan)
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO `commodities` (`nama`, `satuan_baku`, `is_active`) VALUES
  -- 5 Komoditas Utama
  ('Beras',             'kg',    1),
  ('Telur Ayam Ras',    'kg',    1),
  ('Cabai Rawit Merah', 'kg',    1),
  ('Bawang Merah',      'kg',    1),
  ('Minyak Goreng',     'liter', 1),
  -- 1 Komoditas Cadangan
  ('Gula Pasir',        'kg',    1);

-- -----------------------------------------------------------------------------
-- 3. Master Pasar Tradisional Surabaya & Sidoarjo + Warung Generik (6 Wilayah)
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO `markets` (`nama`, `wilayah`, `jenis_tempat`, `is_active`) VALUES
  -- Pasar Tradisional - Surabaya Pusat
  ('Pasar Genteng Baru',              'Surabaya Pusat',   'pasar_tradisional', 1),
  ('Pasar Blauran',                   'Surabaya Pusat',   'pasar_tradisional', 1),
  -- Pasar Tradisional - Surabaya Timur
  ('Pasar Tambahrejo',                'Surabaya Timur',   'pasar_tradisional', 1),
  ('Pasar Pucang Anom',               'Surabaya Timur',   'pasar_tradisional', 1),
  ('Pasar Keputih',                   'Surabaya Timur',   'pasar_tradisional', 1),
  -- Pasar Tradisional - Surabaya Barat
  ('Pasar Manukan',                   'Surabaya Barat',   'pasar_tradisional', 1),
  ('Pasar Dukuh Kupang',              'Surabaya Barat',   'pasar_tradisional', 1),
  -- Pasar Tradisional - Surabaya Utara
  ('Pasar Pabean',                    'Surabaya Utara',   'pasar_tradisional', 1),
  ('Pasar Kapasan',                   'Surabaya Utara',   'pasar_tradisional', 1),
  -- Pasar Tradisional - Surabaya Selatan
  ('Pasar Wonokromo',                 'Surabaya Selatan', 'pasar_tradisional', 1),
  ('Pasar Soponyono',                 'Surabaya Selatan', 'pasar_tradisional', 1),
  -- Pasar Tradisional - Sidoarjo
  ('Pasar Larangan',                  'Sidoarjo',         'pasar_tradisional', 1),
  ('Pasar Krian',                     'Sidoarjo',         'pasar_tradisional', 1),
  ('Pasar Porong',                    'Sidoarjo',         'pasar_tradisional', 1),

  -- Entri Generik Warung untuk Keenam Wilayah Baku
  ('Warung Sekitar Surabaya Pusat',   'Surabaya Pusat',   'warung',            1),
  ('Warung Sekitar Surabaya Timur',   'Surabaya Timur',   'warung',            1),
  ('Warung Sekitar Surabaya Barat',   'Surabaya Barat',   'warung',            1),
  ('Warung Sekitar Surabaya Utara',   'Surabaya Utara',   'warung',            1),
  ('Warung Sekitar Surabaya Selatan', 'Surabaya Selatan', 'warung',            1),
  ('Warung Sekitar Sidoarjo',         'Sidoarjo',         'warung',            1);

-- -----------------------------------------------------------------------------
-- 4. Sampel Data Referensi PIHPS (14 Hari Kalender Terakhir - Khusus Hari Kerja)
--    Sabtu (DAYOFWEEK = 7) dan Minggu (DAYOFWEEK = 1) sengaja tidak diisi
--    sesuai pola terbit PIHPS & untuk menguji aturan fallback hari kerja (FR-43).
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO `reference_prices` (`commodity_id`, `wilayah`, `tanggal`, `harga_pihps`)
SELECT
  c.`id` AS `commodity_id`,
  w.`wilayah`,
  DATE_SUB(CURDATE(), INTERVAL d.`day_offset` DAY) AS `tanggal`,
  ROUND((cb.`harga_dasar` + w.`selisih_wilayah` + (d.`fluktuasi` * cb.`skala_fluktuasi`)) / 50) * 50 AS `harga_pihps`
FROM `commodities` AS c
INNER JOIN (
  SELECT 'Beras'             AS `nama`, 15000 AS `harga_dasar`,  100 AS `skala_fluktuasi`
  UNION ALL SELECT 'Telur Ayam Ras',    28500,  250
  UNION ALL SELECT 'Cabai Rawit Merah', 46000,  750
  UNION ALL SELECT 'Bawang Merah',      36000,  500
  UNION ALL SELECT 'Minyak Goreng',     17800,  100
  UNION ALL SELECT 'Gula Pasir',        17600,  100
) AS cb
  ON cb.`nama` = c.`nama`
CROSS JOIN (
  SELECT 'Surabaya Pusat'        AS `wilayah`,  200 AS `selisih_wilayah`
  UNION ALL SELECT 'Surabaya Timur',            100
  UNION ALL SELECT 'Surabaya Barat',            150
  UNION ALL SELECT 'Surabaya Utara',           -100
  UNION ALL SELECT 'Surabaya Selatan',            0
  UNION ALL SELECT 'Sidoarjo',                 -250
) AS w
CROSS JOIN (
  SELECT  0 AS `day_offset`,  2 AS `fluktuasi`
  UNION ALL SELECT  1,  1
  UNION ALL SELECT  2,  1
  UNION ALL SELECT  3,  0
  UNION ALL SELECT  4,  0
  UNION ALL SELECT  5, -1
  UNION ALL SELECT  6, -1
  UNION ALL SELECT  7,  0
  UNION ALL SELECT  8,  1
  UNION ALL SELECT  9,  2
  UNION ALL SELECT 10,  1
  UNION ALL SELECT 11,  0
  UNION ALL SELECT 12, -1
  UNION ALL SELECT 13, -2
) AS d
WHERE DAYOFWEEK(DATE_SUB(CURDATE(), INTERVAL d.`day_offset` DAY)) NOT IN (1, 7)
ORDER BY `tanggal` ASC, c.`id` ASC, w.`wilayah` ASC;
