# HargaPantau

Aplikasi pemantauan harga bahan pokok berbasis partisipasi warga untuk wilayah **Surabaya dan Sidoarjo** dengan normalisasi satuan beli praktis otomatis, deteksi anomali statistik (*Interquartile Range* kuartil R-7 & aturan *cold-start* 40% PIHPS), moderasi admin, serta perbandingan terhadap data resmi **PIHPS Bank Indonesia**.

- **Pengembang:** Steven Krisna Putra (`23051214142`) — S1 Sistem Informasi, Fakultas Teknik, Universitas Negeri Surabaya
- **Video Demo YouTube:** https://youtu.be/DdGSfXpB6Bo

---

## Fitur Utama

- **Autentikasi & Role-Based Access Control (JWT + bcrypt):** Registrasi akun warga, login token JWT, proteksi rute `warga` dan `admin` (`401`/`403`), serta auto-redirect saat sesi kedaluwarsa.
- **Pelaporan Harga & Normalisasi Satuan Otomatis:** Input harga dalam pecahan satuan beli praktis (`100g`, `250g`, `500g`, `1kg` atau `250ml`, `500ml`, `1L`, `2L`) dengan pratinjau konversi *real-time* ke satuan baku (`kg`/`liter`), pembatasan 3 laporan/komoditas/hari (`429`), dan riwayat laporan pribadi.
- **Harga Acuan & Grafik Tren:** Perhitungan median, min, max, jumlah laporan 7 hari terakhir (peringatan *"Data belum cukup"* jika $< 3$ laporan), serta grafik garis tren 7 dan 14 hari menggunakan `fl_chart`.
- **Deteksi Anomali IQR R-7 & Moderasi Admin:** Evaluasi otomatis terhadap laporan asli 7 hari terakhir memakai kuartil interpolasi linear R-7 ($[Q_1 - 1{,}5 \times \text{IQR}, \; Q_3 + 1{,}5 \times \text{IQR}]$) serta aturan *cold-start* ($> 40\%$ dari PIHPS jika pembanding $< 5$), dilanjutkan antrean moderasi admin (`approved`/`rejected`).
- **Banding PIHPS & Fallback Hari Kerja:** Perbandingan median khusus `pasar_tradisional` terhadap referensi PIHPS beserta *fallback* otomatis ke hari kerja terakhir pada akhir pekan/hari libur.
- **Master Data (Admin):** CRUD komoditas dan pasar/warung (6 wilayah baku Surabaya & Sidoarjo + entri generik `"Warung Sekitar [Wilayah]"`) dengan mekanisme *soft delete* (`is_active = 0`).

---

## Arsitektur & Teknologi (100% Lokal)

- **Frontend:** Flutter Web (Google Chrome port `5050`) — `dio`, `provider`, `go_router`, `fl_chart`, `flutter_secure_storage`, `intl`, `flutter_dotenv`
- **Backend:** Python FastAPI (`http://127.0.0.1:8000/api/v1`) — SQLAlchemy, PyMySQL, PyJWT, bcrypt, Pydantic
- **Database:** MySQL 8 / MariaDB lokal via XAMPP (`127.0.0.1:3306`, database `hargapantau`, engine `InnoDB`, charset `utf8mb4_unicode_ci`)

```text
hargapantau/
├── database/
│   ├── schema.sql               # DDL 5 tabel utama, FK, CHECK, & indeks komposit
│   ├── seed.sql                 # Akun awal, 6 komoditas, pasar/warung 6 wilayah, PIHPS 14 hari kerja
│   └── generate_synthetic.py    # Generator 180 normal + 20 anomali + benchmark 1.000 data
├── backend/
│   ├── app/                     # core, models, schemas, services, controllers, routes, main.py
│   ├── tests/                   # 25 unit test pytest (konversi, IQR R-7, cold-start, PIHPS)
│   ├── .env.example
│   └── requirements.txt
└── frontend/
    ├── lib/                     # core, models, repositories, providers, widgets, screens, main.dart
    ├── test/                    # 6 widget & model test Flutter
    ├── web/
    ├── .env.example
    └── pubspec.yaml
```

---

## Panduan Instalasi & Menjalankan Secara Lokal

### 1. Database MySQL (XAMPP / phpMyAdmin)
1. Nyalakan **MySQL** dan **Apache** pada **XAMPP Control Panel**.
2. Buka http://localhost/phpmyadmin → tab **Import** → impor `database/schema.sql`.
3. Setelah database `hargapantau` terbentuk, impor `database/seed.sql`.

### 2. Backend FastAPI (`http://127.0.0.1:8000`)
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\pip install -r requirements.txt
Copy-Item .env.example .env
.\.venv\Scripts\uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```
Dokumentasi interaktif Swagger UI tersedia di http://127.0.0.1:8000/docs.

### 3. Frontend Flutter Web (`http://localhost:5050`)
```powershell
cd frontend
Copy-Item .env.example .env
flutter pub get
flutter run -d chrome --web-port=5050
```
> **Penting:** Gunakan `--web-port=5050` agar sesuai dengan konfigurasi `CORS_ORIGINS` pada backend.

### 4. *(Opsional)* Simulasi Data Sintetis & Benchmark Kinerja
Pastikan MySQL dan FastAPI berjalan, lalu jalankan dari root proyek:
```powershell
python database\generate_synthetic.py
```

---

## Akun Uji Default

| Role | Email | Password |
|---|---|---|
| **Admin** | `admin@hargapantau.id` | `admin123` |
| **Warga** | `warga@hargapantau.id` | `warga123` |

---

## Ringkasan Endpoint REST API (`/api/v1`)

| Method | Endpoint | Fungsi | Akses |
|---|---|---|---|
| `POST` | `/auth/register` | Daftar akun warga baru | Publik |
| `POST` | `/auth/login` | Masuk dan dapatkan token JWT | Publik |
| `GET` | `/auth/me` | Profil dan role pengguna aktif | Login |
| `GET` | `/commodities` | Daftar komoditas aktif + opsi satuan | Login |
| `POST`, `PUT`, `DELETE` | `/commodities`, `/commodities/{id}` | Kelola komoditas (*soft delete*) | Admin |
| `GET` | `/markets?area=` | Daftar pasar/warung aktif per wilayah baku | Login |
| `POST`, `PUT`, `DELETE` | `/markets`, `/markets/{id}` | Kelola pasar/warung (*soft delete*) | Admin |
| `POST` | `/reports` | Kirim laporan harga (limit 3/komoditas/hari) | Warga |
| `POST` | `/reports/synthetic` | Kirim laporan simulasi sintetis + evaluasi IQR | Admin |
| `GET` | `/reports/mine` | Riwayat laporan pribadi | Warga |
| `GET` | `/reports/flagged` | Antrean moderasi `flagged` + sebaran kuartil | Admin |
| `PATCH` | `/reports/{id}` | Setujui (`approved`) atau tolak (`rejected`) | Admin |
| `GET` | `/prices?commodity=&area=` | Median, min, max, jumlah laporan (7 hari) | Login |
| `GET` | `/prices/trend?commodity=&area=&days=` | Tren median harian (`7` atau `14` hari) | Login |
| `GET` | `/prices/compare?commodity=&area=&date=` | Banding pasar tradisional vs PIHPS (*fallback* hari kerja) | Login |

---

## Hasil Pengujian & Evaluasi

| Pengujian / Metrik | Hasil | Target |
|---|---|---|
| Unit Test Backend (`pytest tests -v`) | **25/25 lulus** (0 warning) | 100% lulus |
| Static Analysis & Widget Test Frontend | **`flutter analyze` 0 isu**, **6/6 lulus** | 0 isu & 100% lulus |
| Akurasi Pasar Tradisional vs PIHPS (MAPE, 30 pasangan) | **1,77%** *(1,83% pasca-simulasi 1.000 baris)* | $\le 15\%$ |
| Deteksi Anomali IQR R-7 (200 laporan uji) | **Precision 100%**, **Recall 100%**, **F1-Score 100%** | Recall $\ge 80\%$ |
| Latensi HTTP `GET /api/v1/prices` (~1.000 baris MySQL) | **Rata-rata 4,13 ms** (min 3,41 ms, max 5,00 ms) | $< 2.000\text{ ms}$ |
