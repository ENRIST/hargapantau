# PRD HargaPantau

*Product Requirements Document · Project UAS · Versi 1.2 · 1 Desember 2026*

**Ringkasan Pembaruan (Versi 1.1 $\rightarrow$ Versi 1.2):**
1. **Lingkungan Eksekusi 100% Lokal:** Seluruh arsitektur backend REST API dan database MySQL dijalankan secara lokal menggunakan XAMPP/Laragon (**phpMyAdmin**) tanpa proses *deploy* VPS/hosting online maupun distribusi APK publik.
2. **Evaluasi Berbasis Data Sintetis Penuh:** Pengumpulan data lapangan dari responden dihapus dan diganti dengan skrip generator data sintetis (`generate_synthetic`) yang mencakup skenario harga normal ($\ge 150$ laporan) serta skenario anomali ($20\text{--}30$ laporan berlabel `is_anomaly_ground_truth = 1`).
3. **Penyempurnaan Skema SQL & Aturan Bisnis:** Penambahan kolom `harga_input`, `satuan_input` (konversi satuan beli praktis otomatis ke satuan baku), kolom `is_anomaly_ground_truth`, standardisasi daftar wilayah baku Surabaya & Sidoarjo, entri lokasi generik warung per wilayah, serta aturan *fallback* hari kerja terakhir pada perbandingan PIHPS.
4. **Penyesuaian Metrik Usability & Linimasa:** Evaluasi kegunaan disesuaikan menjadi **Black-Box Testing** dan **uji waktu respons API** (atau Mini-SUS internal jika tersedia), serta penyesuaian jadwal Minggu 1–4 agar berfokus penuh pada pengembangan, simulasi data sintetis, dan penulisan artikel jurnal.

---

## 1. Ringkasan Produk

HargaPantau adalah aplikasi mobile (Flutter) untuk memantau harga bahan pokok berbasis partisipasi warga. Pengguna melaporkan harga komoditas yang ditemui di pasar tradisional, warung, atau swalayan. Backend mengolah laporan menjadi harga acuan per wilayah (median), menandai laporan tidak wajar menggunakan metode *Interquartile Range* (IQR) untuk dimoderasi admin, dan membandingkan hasilnya dengan data referensi PIHPS Bank Indonesia.

| Item | Keterangan |
|---|---|
| Platform | Android (Flutter Emulator / HP via jaringan LAN) + backend REST API lokal |
| Database | MySQL / MariaDB (dikelola lokal melalui phpMyAdmin pada XAMPP/Laragon) |
| Pengguna | Warga dan Admin (2 role dengan pembatasan akses JWT) |
| Waktu pengerjaan | 4 minggu, deadline saat UAS |
| Output UAS | Link video YouTube, link repo GitHub, draf artikel ilmiah (format jurnal SI), file APK debug/rilis lokal |
| Batasan Keras | Dilarang memakai Firebase/Supabase; seluruh data melewati REST API sendiri ke MySQL lokal |

## 2. Latar Belakang dan Masalah

1. Harga bahan pokok berbeda antar pasar dan warung, dan berubah dalam hitungan hari.
2. Data resmi PIHPS berasal dari survei pada sampel pasar dan kota tertentu serta hanya diterbitkan pada hari kerja, sehingga warung, pasar kecil, dan pergerakan harga di akhir pekan tidak selalu terwakili.
3. Warga tidak memiliki acuan cepat di ponsel untuk menilai apakah suatu harga yang ditemui di lapangan masih tergolong wajar.
4. Data partisipasi warga (*crowdsourcing*) rawan salah input, salah satuan beli (ons/250g/500g), atau manipulasi ekstrem, sehingga membutuhkan normalisasi satuan dan validasi statistik otomatis, bukan sekadar penampung laporan.

## 3. Tujuan dan Metrik Keberhasilan

| Tujuan | Metrik | Target |
|---|---|---|
| Aplikasi *end-to-end* berjalan lokal (Flutter, REST API, MySQL) | Seluruh fitur wajib (P0) lolos *Black-Box Testing* | 100% skenario wajib lolos |
| Kinerja pemrosesan statistik cepat | Waktu respons endpoint median & IQR pada $1.000$ data uji | $< 2\text{ detik}$ |
| Harga acuan mendekati data resmi | MAPE median aplikasi (pasar tradisional) vs PIHPS | $\le 15\%$ (hipotesis awal; dilaporkan apa adanya) |
| Deteksi laporan tidak wajar efektif | *Precision*, *Recall*, dan *F1-Score* IQR pada laporan anomali sintetis | *Recall* $\ge 80\%$ |
| Data simulasi memadai untuk analisis ilmiah | Jumlah laporan sintetis tergenerasi melalui API | $\ge 150$ laporan normal + $20\text{--}30$ laporan anomali |

> **Prinsip Kejujuran Akademik:** Target angka di atas adalah hipotesis awal evaluasi. Apabila hasil pengujian simulasi berbeda dari target, hasil nyata tetap dilaporkan secara objektif dan dianalisis faktor penyebabnya di dalam draf artikel ilmiah—tidak direkayasa atau disesuaikan.

## 4. Pengguna

**Persona 1: Warga (pelapor dan pembaca)**
- **Kebutuhan:** Mengetahui harga acuan wajar sebelum berbelanja dan berkontribusi melaporkan harga di pasar atau warung sekitar.
- **Kendala:** Waktu input singkat di lapangan, sering membeli dalam pecahan satuan (misalnya $250\text{ gram}$ atau $500\text{ gram}$), dan menginginkan formulir cepat di ponsel.

**Persona 2: Admin**
- **Kebutuhan:** Menjaga kualitas data harga acuan, memoderasi laporan mencurigakan, serta mengelola master data komoditas dan pasar.
- **Kendala:** Tidak memungkinkan memeriksa seluruh laporan masuk satu per satu secara manual.

## 5. Ruang Lingkup

### 5.1 Termasuk (In Scope)
- Registrasi, login, dan pembatasan akses per role (`warga` dan `admin`) berbasis JWT
- Pelaporan harga dengan pilihan satuan beli praktis dan konversi otomatis ke satuan baku (`kg` atau `liter`)
- Perhitungan harga acuan (median) per komoditas dan wilayah baku
- Grafik tren harga harian (periode 7 dan 14 hari)
- Deteksi laporan tidak wajar otomatis (IQR R-7 + aturan *cold-start*) dan moderasi admin
- Perbandingan dengan data PIHPS (import manual CSV lewat phpMyAdmin/seed) beserta *fallback* hari kerja terakhir
- Kelola master data komoditas dan pasar/lokasi (termasuk entri generik warung per wilayah)
- Skrip generator data sintetis otomatis untuk simulasi evaluasi MAPE, *Precision*, dan *Recall*

### 5.2 Tidak Termasuk (Out of Scope)
- *Deploy* server VPS/cloud hosting online maupun konfigurasi domain/HTTPS publik
- Pengumpulan data lapangan dari responden eksternal / survei massal
- Integrasi API eksternal atau *scraping* otomatis situs PIHPS
- Pembayaran, fitur chat, interaksi sosial, versi iOS/web, dan notifikasi *push*

### 5.3 Fitur Opsional (Hanya jika seluruh P0 selesai sebelum Minggu 4; pilih maksimal satu)
- Voting "sesuai / tidak sesuai" pada laporan pengguna lain (`FR-60`)
- Alert ambang kenaikan harga di dalam aplikasi (`FR-61`)
- Skor reputasi pelapor (`FR-62`)

## 6. Kebutuhan Fungsional

Prioritas: **P0** wajib selesai, **P1** opsional.

### 6.1 Autentikasi dan Akun

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-01 | Pengguna dapat mendaftar dengan nama, email, dan password; role default registrasi publik adalah `warga` | P0 |
| FR-02 | Pengguna dapat login dan menerima token JWT berwaktu kedaluwarsa | P0 |
| FR-03 | Password disimpan di MySQL sebagai hash (`bcrypt` atau setara) | P0 |
| FR-04 | Endpoint admin hanya dapat diakses role `admin`; role lain ditolak dengan HTTP `403` | P0 |
| FR-05 | Jika token kedaluwarsa (`401`), aplikasi Flutter menghapus token lokal dan kembali ke layar login | P0 |
| FR-06 | Skrip `seed.sql` menyediakan minimal satu akun default `admin` dan beberapa akun simulasi `warga` untuk pengujian | P0 |

### 6.2 Pelaporan Harga

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-10 | Warga mengirim laporan berisi: komoditas, pasar/lokasi, harga beli (`harga_input`), satuan beli praktis (`satuan_input`, misal `100g`, `250g`, `500g`, `1kg` atau `250ml`, `500ml`, `1L`, `2L`), dan tanggal amati. Atribut `jenis_tempat` tidak diinput manual di form, melainkan diwarisi otomatis dari tabel `markets` | P0 |
| FR-11 | Daftar komoditas, pasar/lokasi (difilter berdasarkan wilayah baku), dan opsi satuan diambil dari API dan ditampilkan sebagai dropdown | P0 |
| FR-12 | Backend memvalidasi input (`harga_input > 0`, komoditas dan pasar aktif/valid, satuan kompatibel, tanggal tidak di masa depan) serta mengonversi harga otomatis ke `satuan_baku` (`kg` atau `liter`) | P0 |
| FR-13 | Warga dapat melihat riwayat laporan sendiri beserta nominal input asli, harga terkonversi, status, dan `flag_reason` | P0 |
| FR-14 | Pembatasan jumlah laporan per pengguna per komoditas per hari maksimal 3 laporan (HTTP `429`) untuk mencegah spam (dapat di-*bypass* khusus oleh token/flag generator simulasi apabila diperlukan) | P0 |

### 6.3 Harga Acuan dan Tren

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-20 | Sistem menghitung median harga per komoditas dan wilayah baku dari laporan berstatus `valid` atau `approved` dalam 7 hari terakhir | P0 |
| FR-21 | Tampilan harga menunjukkan median, minimum, maksimum, jumlah laporan, dan waktu pembaruan terakhir | P0 |
| FR-22 | Grafik garis tren median harian untuk periode 7 atau 14 hari terakhir | P0 |
| FR-23 | Jika jumlah laporan valid/approved kurang dari 3, antarmuka menampilkan peringatan "Data belum cukup" | P0 |

### 6.4 Deteksi Anomali dan Moderasi

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-30 | Setiap laporan baru dievaluasi terhadap sebaran laporan berstatus `valid`/`approved` 7 hari terakhir pada komoditas dan wilayah yang sama menggunakan metode IQR | P0 |
| FR-31 | Laporan dengan harga terkonversi di luar batas $[Q_1 - 1,5 \times \text{IQR}, \; Q_3 + 1,5 \times \text{IQR}]$ otomatis berstatus `flagged` dan menyimpan penjelasan pada `flag_reason` | P0 |
| FR-32 | Aturan *cold-start*: jika laporan pembanding kurang dari 5, gunakan aturan cadangan berupa penandaan `flagged` apabila harga menyimpang lebih dari $40\%$ dari harga PIHPS terakhir; jika data PIHPS tidak ada, status tetap `valid` dengan catatan data minim | P0 |
| FR-33 | Laporan `flagged` dan `rejected` tidak ikut perhitungan median publik maupun grafik tren | P0 |
| FR-34 | Admin melihat antrean laporan `flagged` beserta `flag_reason` dan ringkasan sebaran harga pembanding, lalu dapat mengubah status menjadi `approved` atau `rejected` | P0 |

### 6.5 Perbandingan PIHPS

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-40 | Data PIHPS dimasukkan manual (via menu Import CSV di phpMyAdmin atau skrip `seed.sql`) ke tabel `reference_prices` | P0 |
| FR-41 | Layar banding menampilkan median aplikasi, harga PIHPS, dan selisih persen untuk komoditas, wilayah, dan tanggal yang dipilih | P0 |
| FR-42 | Perbandingan hanya memakai laporan dari lokasi berjenis `pasar_tradisional` agar setara dengan cakupan survei PIHPS | P0 |
| FR-43 | *Fallback* hari libur/akhir pekan: apabila tidak ada catatan PIHPS tepat pada tanggal yang diminta (Sabtu/Minggu/hari libur), sistem otomatis memakai data PIHPS hari kerja terakhir (`tanggal <= date`) dan menampilkan tanggal rujukan tersebut di layar | P0 |

### 6.6 Master Data (Admin)

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-50 | Admin dapat menambah, mengubah, dan menonaktifkan komoditas | P0 |
| FR-51 | Admin dapat menambah, mengubah, dan menonaktifkan pasar/lokasi dengan memilih wilayah dari daftar baku serta `jenis_tempat` (`pasar_tradisional`, `warung`, `swalayan`) | P0 |
| FR-52 | Komoditas atau pasar yang sudah direferensikan oleh laporan tidak dapat dihapus permanen (*soft delete* lewat `is_active = 0`) | P0 |

### 6.7 Fitur Opsional

| ID | Kebutuhan | Prioritas |
|---|---|---|
| FR-60 | Pengguna dapat memberi suara "sesuai/tidak sesuai" pada laporan orang lain (satu suara per pengguna per laporan) | P1 |
| FR-61 | Pengguna dapat memasang alert ambang kenaikan harga dan melihat pemberitahuan di dalam aplikasi | P1 |
| FR-62 | Skor reputasi pelapor memengaruhi bobot laporan | P1 |

## 7. Kebutuhan Non-Fungsional

| Kategori | Kebutuhan |
|---|---|
| Keamanan | JWT berkedaluwarsa, hash password (`bcrypt`), validasi input di backend, query berparameter (*prepared statement*) untuk mencegah SQL injection, secret hanya di `.env` |
| Kinerja | Endpoint harga merespons di bawah $2\text{ detik}$ pada data uji hingga $1.000$ laporan sintetis; tabel `price_reports` diberi indeks komposit |
| Keandalan | Semua endpoint mengembalikan format error JSON seragam dan kode status HTTP yang akurat |
| Kegunaan | Form lapor dapat diisi kurang dari 1 menit; setiap layar menangani kondisi `loading`, `error` (dengan tombol Coba Lagi), dan `empty` (data kosong) |
| Kompatibilitas | Android 8.0 (API 26) ke atas; MySQL 8.0 / MariaDB (XAMPP/Laragon) |
| Pemeliharaan | Pemisahan lapisan ketat: `screens -> providers -> repositories -> api_client` di Flutter; `routes -> controllers -> services -> models` di backend |
| Privasi | Data pribadi minimal (nama dan email); laporan ditampilkan tanpa identitas pelapor ke pengguna lain |

## 8. Alur Pengguna Utama

**Melapor harga (Warga)**
1. Warga login lalu membuka menu Lapor.
2. Memilih wilayah baku, memilih pasar/lokasi (termasuk opsi generik "Warung Sekitar [Wilayah]"), memilih komoditas, mengisi nominal harga beli, memilih satuan beli praktis, dan memilih tanggal amati, lalu mengirim.
3. Backend memvalidasi input, mengonversi harga ke satuan baku (`kg`/`liter`), mewarisi `jenis_tempat` dari tabel `markets`, dan mengevaluasi kewajaran dengan IQR atau aturan *cold-start*.
4. Status tersimpan sebagai `valid` atau `flagged`, dan hasilnya langsung tampil di layar Riwayat.

**Moderasi (Admin)**
1. Admin membuka antrean `flagged`.
2. Admin melihat nominal input asli, harga terkonversi, `flag_reason`, serta sebaran harga pembanding ($Q_1$, median, $Q_3$, atau harga PIHPS).
3. Admin menyetujui (`approved`) atau menolak (`rejected`).

**Melihat dan membandingkan harga (Warga & Admin)**
1. Pengguna membuka Dashboard lalu memilih komoditas dan wilayah baku.
2. Aplikasi menampilkan median, rentang harga (min–max), jumlah laporan, dan grafik tren 7/14 hari.
3. Di layar Banding, pengguna melihat selisih median pasar tradisional terhadap PIHPS beserta tanggal rujukan PIHPS yang dipakai.

## 9. Aturan Bisnis dan Algoritma

- **Status laporan:** `valid` (lolos otomatis), `flagged` (menunggu moderasi admin), `approved` (disetujui admin), `rejected` (ditolak admin). Hanya `valid` dan `approved` yang dihitung dalam median publik dan grafik tren.
- **Normalisasi satuan otomatis:** Semua harga acuan diolah per satuan baku komoditas (`kg` atau `liter`). Dropdown satuan beli praktis pada form lapor:
  - Komoditas `kg`: `100g` ($\times 10$), `250g` ($\times 4$), `500g` ($\times 2$), `1kg` ($\times 1$).
  - Komoditas `liter`: `250ml` ($\times 4$), `500ml` ($\times 2$), `1L` ($\times 1$), `2L` ($\div 2$).
  - Nilai asli tetap dicatat pada `harga_input` dan `satuan_input` sebagai jejak audit.
- **Standardisasi wilayah & cakupan warung:** Wilayah dikunci ke daftar baku: `Surabaya Pusat`, `Surabaya Timur`, `Surabaya Barat`, `Surabaya Utara`, `Surabaya Selatan`, dan `Sidoarjo`. Untuk mengakomodasi laporan warung tanpa mendaftarkan ratusan warung satu per satu, tabel `markets` menyediakan entri generik `"Warung Sekitar [Wilayah]"` bertipe `warung`.
- **Median:** Nilai tengah harga terkonversi pada jendela 7 hari terakhir. Dipilih dibandingkan *mean* karena tahan terhadap nilai ekstrem (*outlier*).
- **IQR (Kuartil R-7):**
  - $Q_1$ (persentil ke-25) dan $Q_3$ (persentil ke-75) dihitung di lapisan *service* backend menggunakan metode **interpolasi linear R-7** (setara `PERCENTILE.INC` di Excel/Google Sheets dan default NumPy) dari harga laporan pembanding (`valid`/`approved`) 7 hari terakhir.
  - $\text{IQR} = Q_3 - Q_1$; $\text{batas bawah} = Q_1 - 1,5 \times \text{IQR}$; $\text{batas atas} = Q_3 + 1,5 \times \text{IQR}$.
  - Laporan di luar batas ditandai `flagged`. Minimal dibutuhkan 5 laporan pembanding agar IQR diterapkan; jika kurang, gunakan aturan cadangan (`FR-32`).
- **Selisih terhadap PIHPS & MAPE:**
  $$\text{Selisih (\%)} = \frac{|\text{Median Aplikasi} - \text{Harga PIHPS}|}{\text{Harga PIHPS}} \times 100\%$$
  Khusus memakai laporan dari lokasi `pasar_tradisional`. Rata-rata selisih pada seluruh pasangan komoditas dan tanggal pengujian menjadi nilai **MAPE** (*Mean Absolute Percentage Error*).

### Catatan Implementasi di MySQL

Perhitungan median dan kuartil dilakukan di **lapisan service backend** (bukan di SQL) agar mudah diuji dengan *unit test* dan logikanya transparan untuk dibahas di artikel ilmiah:

```sql
SELECT r.harga
FROM price_reports r
JOIN markets m ON r.market_id = m.id
WHERE r.commodity_id = ?
  AND m.wilayah = ?
  AND r.status IN ('valid', 'approved')
  AND r.tanggal_amati >= CURDATE() - INTERVAL 7 DAY
ORDER BY r.harga ASC;
```

## 10. Model Data (MySQL — phpMyAdmin)

| Tabel | Kolom utama |
|---|---|
| `users` | `id`, `nama`, `email` (unik), `password_hash`, `role`, `created_at` |
| `commodities` | `id`, `nama` (unik), `satuan_baku`, `is_active` |
| `markets` | `id`, `nama`, `wilayah`, `jenis_tempat`, `is_active` |
| `price_reports` | `id`, `user_id`, `commodity_id`, `market_id`, `harga_input`, `satuan_input`, `harga`, `tanggal_amati`, `status`, `flag_reason`, `is_anomaly_ground_truth`, `reviewed_by`, `created_at` |
| `reference_prices` | `id`, `commodity_id`, `wilayah`, `tanggal`, `harga_pihps` |

### Skema SQL (`database/schema.sql`)

```sql
CREATE DATABASE IF NOT EXISTS hargapantau
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE hargapantau;

CREATE TABLE users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nama          VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('warga','admin') NOT NULL DEFAULT 'warga',
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE commodities (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nama        VARCHAR(100) NOT NULL UNIQUE,
  satuan_baku ENUM('kg','liter') NOT NULL,
  is_active   TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE markets (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nama         VARCHAR(150) NOT NULL,
  wilayah      ENUM(
                 'Surabaya Pusat',
                 'Surabaya Timur',
                 'Surabaya Barat',
                 'Surabaya Utara',
                 'Surabaya Selatan',
                 'Sidoarjo'
               ) NOT NULL,
  jenis_tempat ENUM('pasar_tradisional','warung','swalayan') NOT NULL,
  is_active    TINYINT(1) NOT NULL DEFAULT 1,
  INDEX idx_markets_wilayah_jenis (wilayah, jenis_tempat)
) ENGINE=InnoDB;

CREATE TABLE price_reports (
  id                      BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id                 INT UNSIGNED NOT NULL,
  commodity_id            INT UNSIGNED NOT NULL,
  market_id               INT UNSIGNED NOT NULL,
  harga_input             DECIMAL(12,2) NOT NULL CHECK (harga_input > 0),
  satuan_input            VARCHAR(20) NOT NULL,
  harga                   DECIMAL(12,2) NOT NULL CHECK (harga > 0),
  tanggal_amati           DATE NOT NULL,
  status                  ENUM('valid','flagged','approved','rejected') NOT NULL DEFAULT 'valid',
  flag_reason             VARCHAR(255) NULL,
  is_anomaly_ground_truth TINYINT(1) NOT NULL DEFAULT 0,
  reviewed_by             INT UNSIGNED NULL,
  created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_reports_user      FOREIGN KEY (user_id)      REFERENCES users(id),
  CONSTRAINT fk_reports_commodity FOREIGN KEY (commodity_id) REFERENCES commodities(id),
  CONSTRAINT fk_reports_market    FOREIGN KEY (market_id)    REFERENCES markets(id),
  CONSTRAINT fk_reports_reviewer  FOREIGN KEY (reviewed_by)  REFERENCES users(id),
  INDEX idx_reports_lookup (commodity_id, market_id, tanggal_amati, status),
  INDEX idx_reports_status (status),
  INDEX idx_reports_user_day (user_id, commodity_id, created_at)
) ENGINE=InnoDB;

CREATE TABLE reference_prices (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  commodity_id INT UNSIGNED NOT NULL,
  wilayah      ENUM(
                 'Surabaya Pusat',
                 'Surabaya Timur',
                 'Surabaya Barat',
                 'Surabaya Utara',
                 'Surabaya Selatan',
                 'Sidoarjo'
               ) NOT NULL,
  tanggal      DATE NOT NULL,
  harga_pihps  DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_ref_commodity FOREIGN KEY (commodity_id) REFERENCES commodities(id),
  UNIQUE KEY uq_ref (commodity_id, wilayah, tanggal)
) ENGINE=InnoDB;
```

### Pemuatan Data PIHPS via phpMyAdmin

Data referensi PIHPS disiapkan dalam file `database/pihps_reference.csv` dengan kolom `(commodity_id, wilayah, tanggal, harga_pihps)`, lalu diimpor langsung melalui tab **Import** pada tabel `reference_prices` di phpMyAdmin (atau via skrip `seed.sql`).

## 11. Spesifikasi API

Base path: `/api/v1`. Format respons JSON; error berbentuk `{ "message": "...", "errors": [...] }`.

| Method | Path | Fungsi | Akses |
|---|---|---|---|
| POST | `/auth/register` | Daftar akun baru (role otomatis `warga`) | Publik |
| POST | `/auth/login` | Masuk, mengembalikan token JWT | Publik |
| GET | `/auth/me` | Profil dan role pengguna aktif | Login |
| GET | `/commodities` | Daftar komoditas aktif beserta opsi satuan | Login |
| POST, PUT, DELETE | `/commodities`, `/commodities/:id` | Kelola komoditas (*soft delete*) | Admin |
| GET | `/markets?area=` | Daftar pasar/lokasi aktif (filter wilayah baku) | Login |
| POST, PUT, DELETE | `/markets`, `/markets/:id` | Kelola pasar/lokasi (*soft delete*) | Admin |
| POST | `/reports` | Kirim laporan harga (konversi satuan + evaluasi IQR otomatis) | Warga |
| GET | `/reports/mine` | Riwayat laporan sendiri | Warga |
| GET | `/reports/flagged` | Antrean moderasi laporan `flagged` | Admin |
| PATCH | `/reports/:id` | Setujui (`approved`) atau tolak (`rejected`) | Admin |
| GET | `/prices?commodity=&area=` | Median, min, max, jumlah laporan (7 hari) | Login |
| GET | `/prices/trend?commodity=&area=&days=` | Data grafik tren harian (`days` = 7 atau 14) | Login |
| GET | `/prices/compare?commodity=&area=&date=` | Median pasar tradisional vs PIHPS + tanggal rujukan | Login |

Kode status HTTP: `200`, `201`, `400`/`422` (validasi), `401` (tidak terautentikasi), `403` (role tidak sesuai), `404`, `409` (duplikat), `429` (melebihi batas 3 laporan/hari).

## 12. Kebutuhan Antarmuka (Layar Flutter)

| Route | Layar | Akses | Isi utama |
|---|---|---|---|
| `/login`, `/register` | Auth | Publik | Form login/daftar dan validasi |
| `/` | Dashboard | Login | Dropdown komoditas dan wilayah baku, kartu harga (median, min, max, jumlah laporan), peringatan `< 3` data, dan grafik tren 7/14 hari |
| `/lapor` | Form lapor | Warga | Dropdown wilayah, dropdown pasar/warung, dropdown komoditas, input harga beli, dropdown satuan beli praktis, pemilih tanggal, preview hasil konversi |
| `/riwayat` | Riwayat | Warga | Daftar laporan pribadi dengan chip status, nominal asli & terkonversi, serta `flag_reason` |
| `/banding` | Perbandingan | Login | Filter komoditas, wilayah, dan tanggal; kartu median pasar tradisional vs PIHPS, selisih persen, dan info tanggal rujukan PIHPS |
| `/admin/flagged` | Moderasi | Admin | Daftar `flagged`, alasan penandaan, ringkasan rentang pembanding, tombol Setujui atau Tolak |
| `/admin/komoditas`, `/admin/pasar` | Master data | Admin | Daftar dan form tambah/ubah/nonaktifkan |

Setiap layar wajib menangani tiga kondisi: `loading`, `error` (dengan tombol Coba Lagi), dan `empty` (data kosong).

## 13. Arsitektur dan Teknologi

- **Mobile:** Flutter (Android) dengan `dio`, `provider`, `go_router`, `fl_chart`, `flutter_secure_storage`, `intl`, `flutter_dotenv`.
- **Backend:** REST API lokal (Express, Laravel, atau FastAPI; pilih satu pada Minggu 1).
- **Database:** MySQL / MariaDB lokal (XAMPP atau Laragon) dikelola menggunakan **phpMyAdmin**.
- **Alur data Flutter:** `screens -> providers -> repositories -> api_client -> backend`.
- **Alur backend:** `routes -> controllers -> services (konversi satuan, median, IQR R-7, perbandingan PIHPS) -> database`.
- **Lingkungan Eksekusi:** 100% lokal di komputer pengembang (`http://10.0.2.2:<PORT>/api/v1` untuk Emulator Android atau IP LAN `http://192.168.x.x:<PORT>/api/v1` untuk pengujian di HP Android fisik melalui jaringan Wi-Fi/hotspot lokal).
- **Larangan:** Firebase dan Supabase tidak dipakai.

### Contoh Konfigurasi `.env` Backend

```env
PORT=3000
DB_HOST=127.0.0.1
DB_PORT=3306
DB_NAME=hargapantau
DB_USER=root
DB_PASSWORD=
JWT_SECRET=ganti_dengan_string_acak
JWT_EXPIRES_IN=1d
```

## 14. Rencana Pengujian dan Evaluasi Ilmiah

| Jenis | Cakupan | Alat / Metode |
|---|---|---|
| Unit test | Fungsi konversi satuan, median, kuartil R-7, IQR, aturan *cold-start* 40%, dan hitung selisih/fallback PIHPS | Test runner backend (`pytest` / `PHPUnit` / `Jest`) |
| Uji API | Seluruh endpoint, termasuk proteksi role admin, limit 3 laporan/hari, dan kode status HTTP | Postman / Swagger / test otomatis |
| Uji database | Constraint (`FOREIGN KEY`, `ENUM`, `CHECK harga > 0`) dan indeks komposit di phpMyAdmin | Skrip SQL / phpMyAdmin |
| Uji fungsional UI (*Black-Box*) | Alur lengkap: auth, lapor berbagai satuan, moderasi admin, dashboard, banding PIHPS, dan handling state error/kosong | Checklist skenario manual di Emulator/HP fisik |
| Uji kinerja | Waktu respons endpoint median & tren pada $1.000$ baris laporan sintetis | Log waktu respons API / Postman Runner |
| Evaluasi akurasi (MAPE) | Perbandingan median aplikasi (pasar tradisional) vs harga PIHPS pada seluruh pasangan komoditas dan tanggal simulasi | Export CSV dari phpMyAdmin $\rightarrow$ Spreadsheet |
| Evaluasi deteksi (IQR) | *Confusion matrix* (*Precision*, *Recall*, *F1-Score*) dengan membandingkan hasil status `flagged` sistem terhadap label `is_anomaly_ground_truth` | Export CSV dari phpMyAdmin $\rightarrow$ Spreadsheet |

**Strategi Simulasi Data Sintetis:**
1. Skrip generator (`database/generate_synthetic`) mengirim $\ge 150$ laporan simulasi harga wajar (`is_anomaly_ground_truth = 0`) yang tersebar pada 5 komoditas utama, wilayah Surabaya/Sidoarjo, dan rentang 7–14 hari terakhir melalui endpoint `POST /reports` (menggunakan beberapa akun warga uji).
2. Setelah distribusi harga terbentuk, skrip menyisipkan $20\text{--}30$ laporan anomali sintetis (`is_anomaly_ground_truth = 1`, misalnya salah ketik nol berlebih, salah satuan ekstrem, atau manipulasi harga terlalu rendah/tinggi) melalui endpoint yang sama agar langsung dievaluasi secara nyata oleh mesin IQR dan aturan *cold-start*.

## 15. Linimasa 4 Minggu

| Minggu | Target Pengembangan Teknis | Target Evaluasi & Artikel Ilmiah |
|---|---|---|
| 1 | Finalisasi framework backend, buat database `hargapantau` & impor `schema.sql` + `seed.sql` di phpMyAdmin, setup Git + `.agent/rules`, auth 2 role (JWT), CRUD master komoditas & pasar | Menyusun Bab Pendahuluan dan Tinjauan Pustaka; verifikasi ketersediaan 5 komoditas di situs PIHPS |
| 2 | Implementasi konversi satuan, endpoint laporan (limit 3/hari), median & tren, proyek Flutter (auth, dashboard, form lapor, riwayat) | Menyusun Bab Metode Penelitian; menyiapkan file CSV data PIHPS manual dan mengimpornya ke phpMyAdmin |
| 3 | Implementasi penuh mesin IQR R-7 (*cold-start* 40%), moderasi admin, layar banding PIHPS (*fallback* hari kerja), maksimal 1 fitur P1 jika sempat, unit test & *Black-Box Testing* | Membangun dan menjalankan skrip generator data sintetis ($\ge 150$ normal + $20\text{--}30$ anomali) serta uji kinerja $1.000$ data |
| 4 | Perbaikan bug UI/API, uji end-to-end di Emulator/HP lokal, build file APK rilis lokal, rapikan repo GitHub & dokumentasi | Export tabel `price_reports` dari phpMyAdmin, hitung MAPE serta *Precision/Recall/F1-Score* di Spreadsheet; selesaikan draf artikel jurnal & rekam video demo YouTube |

## 16. Daftar Pengumpulan (Deliverables)

- **Repo GitHub:** Kode lengkap `mobile/` dan `backend/`, file `database/schema.sql`, `database/seed.sql`, `database/pihps_reference.csv`, skrip generator data sintetis, `.env.example`, `README.md` (panduan instalasi lokal XAMPP/phpMyAdmin, daftar endpoint, akun uji admin & warga, link video), serta riwayat *commit* bertahap.
- **Link Video YouTube:** Video demonstrasi alur utama secara *end-to-end* di lingkungan lokal (login warga, lapor harga dengan konversi satuan, pantau dashboard/tren, banding PIHPS, login admin & moderasi `flagged`, inspeksi database di phpMyAdmin) beserta penjelasan singkat arsitektur sistem.
- **Draf Artikel Ilmiah:** Naskah format jurnal Sistem Informasi berisi Pendahuluan, Tinjauan Pustaka, Metode Penelitian, Hasil Pengujian dan Evaluasi (Black-Box, Kinerja, MAPE, *Precision/Recall/F1-Score* IQR), Pembahasan, dan Kesimpulan.
- **File APK:** Build APK hasil kompilasi proyek Flutter yang disertakan pada rilis GitHub / lampiran pengumpulan.

## 17. Kriteria Selesai (Definition of Done)

- Seluruh kebutuhan fungsional P0 (`FR-01` s.d. `FR-52`) berfungsi normal dan lulus *Black-Box Testing* di lingkungan lokal.
- Tidak terdapat kode, dependensi, maupun konfigurasi Firebase atau Supabase.
- Database MySQL dapat direkonstruksi sepenuhnya melalui import `schema.sql` dan `seed.sql` di phpMyAdmin tanpa error.
- README lengkap dan skrip generator data sintetis dapat dijalankan ulang.
- Hasil evaluasi MAPE, *Precision/Recall/F1-Score* IQR, dan pengujian fungsional/kinerja sudah terhitung dari data simulasi dan dibahas di artikel ilmiah.
- Video demo YouTube, repositori GitHub, file APK, dan draf artikel ilmiah sudah diunggah/diserahkan sebelum batas akhir UAS.

## 18. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Distribusi data sintetis terlalu seragam atau tidak realistis | Evaluasi MAPE dan IQR kurang bermakna di artikel | Variasikan harga sintetis normal dengan sebaran acak wajar ($\pm 3\%\text{--}10\%$) di sekitar data PIHPS dan bedakan harga warung vs pasar tradisional |
| Data PIHPS kosong pada akhir pekan atau komoditas tertentu | Layar banding gagal menampilkan selisih | Pilih 5 komoditas yang pasti dipantau PIHPS, terapkan *fallback* hari kerja terakhir (`FR-43`), dan dokumentasikan keterbatasan di artikel |
| Salah hitung satuan beli (100g/250g/500g) | Bias harga acuan dan lonjakan *false positive* IQR | Sediakan dropdown satuan beli praktis di form lapor dan lakukan konversi otomatis ke satuan baku di backend |
| Perbedaan jenis tempat (warung vs pasar tradisional) | Selisih terhadap PIHPS menjadi bias | Tetapkan `jenis_tempat` pada master tabel `markets`, sediakan entri generik warung per wilayah, dan filter perbandingan khusus `pasar_tradisional` |
| Waktu pengerjaan terbatas (4 minggu) | Fitur inti tidak selesai tepat waktu | Kunci penuh prioritas P0 terlebih dahulu; seluruh fitur P1 otomatis dibuang jika jadwal Minggu 3 mulai ketat |
| Emulator atau HP fisik gagal menghubungi backend lokal | Hambatan pengembangan dan perekaman video demo | Gunakan `10.0.2.2` untuk Emulator Android, ikat server backend ke `0.0.0.0` dan gunakan IP LAN laptop saat memakai HP fisik |
| Perhitungan median & kuartil di SQL rumit | Bug dan sulit diuji | Hitung median dan kuartil R-7 di lapisan *service* backend, bukan di query SQL |
| Keraguan orisinalitas proyek | Pengurangan nilai UAS | Lakukan *commit* Git bertahap per fitur sejak Minggu 1, dokumentasikan progres sendiri di README, dan susun artikel dari hasil simulasi sendiri |

## 19. Asumsi dan Pertanyaan Terbuka

- Database telah dikunci menggunakan **MySQL / MariaDB lokal** (XAMPP/Laragon dengan **phpMyAdmin**). Framework backend REST API (Express, Laravel, atau FastAPI) ditetapkan pada awal Minggu 1.
- Daftar 5 komoditas utama yang digunakan: **beras, telur ayam ras, cabai rawit merah, bawang merah, dan minyak goreng**, dengan **gula pasir** sebagai komoditas cadangan.
- Wilayah pengamatan dibatasi dan distandardisasi ke daftar baku Surabaya dan sekitarnya (`Surabaya Pusat`, `Surabaya Timur`, `Surabaya Barat`, `Surabaya Utara`, `Surabaya Selatan`, dan `Sidoarjo`).
- Ambang penyimpangan $40\%$ pada aturan *cold-start* (`FR-32`) dan batas 3 laporan per komoditas per hari (`FR-14`) merupakan parameter awal yang dapat disesuaikan lewat konfigurasi backend.