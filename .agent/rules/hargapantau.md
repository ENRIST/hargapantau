# PROJECT RULES: HargaPantau (Antigravity IDE)

Dokumen ini adalah aturan mengikat untuk seluruh pembuatan, modifikasi, dan pengujian kode pada workspace `hargapantau/`.

---

## 1. Sumber Kebenaran & Larangan Keras

1. **Rujukan Utama:** Selalu baca `docs/PRD.md` sebelum merancang skema database, endpoint API, maupun layar UI.
2. **DILARANG Firebase & Supabase:** Jangan pernah menginstal, mengimpor, atau mengonfigurasi Firebase (Auth, Firestore, Storage, FCM) maupun Supabase di `backend/` maupun `frontend/`.
3. **DILARANG `flutter create` Ulang:** Proyek Flutter sudah tersedia di folder `frontend/`. Modifikasi langsung file di dalam `frontend/` (terutama `pubspec.yaml` dan `frontend/lib/`). Jangan menghapus folder `frontend/web/`.
4. **DILARANG Emulator Android Config:** Target pengujian UI adalah **Flutter Web di Google Chrome** (`http://localhost:5050`), bukan Android Emulator. Jangan gunakan alamat `10.0.2.2`.
5. **Bahasa:** Seluruh teks antarmuka aplikasi, pesan validasi/error API (`message`), dan `flag_reason` wajib menggunakan **Bahasa Indonesia** yang baku dan jelas.

---

## 2. Lingkungan Eksekusi Lokal (100% Laptop)

- **Database:** MySQL / MariaDB via XAMPP (`127.0.0.1:3306`), nama database `hargapantau`, engine `InnoDB`, charset `utf8mb4_unicode_ci`. Dikelola secara visual via `http://localhost/phpmyadmin`.
- **Backend Server:** FastAPI berjalan di `http://127.0.0.1:8000` dengan prefix `/api/v1` (Swagger UI di `http://127.0.0.1:8000/docs`).
- **Frontend Server:** Flutter Web berjalan di Google Chrome dengan port tetap `5050` (`flutter run -d chrome --web-port=5050`).
- **CORS Wajib di Backend:** `CORSMiddleware` wajib mengizinkan origin `["http://localhost:5050", "http://127.0.0.1:5050"]`, `allow_credentials=True`, `allow_methods=["*"]`, dan `allow_headers=["*"]`.
- **Base URL Frontend (`frontend/.env`):** Wajib berisi `BASE_URL=http://127.0.0.1:8000/api/v1`.

---

## 3. Struktur Direktori Terkunci (Monorepo)

Jangan membuat folder baru di luar struktur berikut:

```text
hargapantau/
├── .agent/
│   └── rules/
│       └── hargapantau.md
├── docs/
│   └── PRD.md
├── database/
│   ├── schema.sql
│   ├── seed.sql
│   └── generate_synthetic.py
├── backend/
│   ├── app/
│   │   ├── core/          # config.py, database.py, security.py (JWT & bcrypt)
│   │   ├── models/        # user.py, commodity.py, market.py, price_report.py, reference_price.py
│   │   ├── schemas/       # Pydantic request & response schemas
│   │   ├── services/      # unit_converter.py, iqr_service.py, price_service.py, pihps_service.py
│   │   ├── controllers/   # auth_controller.py, master_controller.py, report_controller.py, price_controller.py
│   │   ├── routes/        # auth.py, commodities.py, markets.py, reports.py, prices.py
│   │   └── main.py        # FastAPI app, CORS, global exception handler
│   ├── tests/             # test_converter.py, test_iqr.py, test_prices.py
│   ├── .env
│   ├── .env.example
│   └── requirements.txt
└── frontend/
    ├── lib/
    │   ├── core/          # api_client.dart, app_router.dart, constants.dart, app_theme.dart
    │   ├── models/        # user_model.dart, commodity_model.dart, market_model.dart, report_model.dart, price_summary_model.dart
    │   ├── repositories/  # auth_repository.dart, master_repository.dart, report_repository.dart, price_repository.dart
    │   ├── providers/     # auth_provider.dart, master_provider.dart, report_provider.dart, price_provider.dart
    │   ├── screens/
    │   │   ├── auth/      # login_screen.dart, register_screen.dart
    │   │   ├── warga/     # dashboard_screen.dart, lapor_screen.dart, riwayat_screen.dart, banding_screen.dart
    │   │   └── admin/     # flagged_screen.dart, master_komoditas_screen.dart, master_pasar_screen.dart
    │   ├── widgets/       # state_view.dart (loading/error/empty), status_chip.dart, app_drawer.dart
    │   └── main.dart
    ├── pubspec.yaml
    └── .env
```
