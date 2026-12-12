"""Skrip Generator Data Sintetis & Pengujian Evaluasi Ilmiah HargaPantau.

Menembak REST API lokal (`http://127.0.0.1:8000/api/v1`) memakai `requests` untuk:
1. Login akun admin dan mendaftarkan/login beberapa akun warga simulasi.
2. Mengirim 180 laporan normal (`is_synthetic = 0`) selama 14 hari terakhir pada
   5 komoditas utama di 6 wilayah baku Surabaya & Sidoarjo untuk evaluasi MAPE.
3. Mengirim 20 laporan palsu sintetis anomali (`is_synthetic = 1`,
   `is_anomaly_ground_truth = 1`) dengan pola kelebihan nol, terlalu rendah, dan
   terlalu tinggi untuk evaluasi deteksi IQR (Precision, Recall, F1-Score).
4. Menambah beban hingga ~1.000 baris di database lalu mengukur rata-rata waktu
   respons (ms) endpoint `GET /api/v1/prices` (target non-fungsional < 2000 ms).

Cara menjalankan (pastikan MySQL XAMPP & backend FastAPI aktif):
    python database/generate_synthetic.py
"""

from __future__ import annotations

import argparse
import random
import statistics
import sys
import time
from datetime import date, timedelta
from typing import Any

import requests

DEFAULT_BASE_URL = "http://127.0.0.1:8000/api/v1"

WILAYAH_BAKU = [
    "Surabaya Pusat",
    "Surabaya Timur",
    "Surabaya Barat",
    "Surabaya Utara",
    "Surabaya Selatan",
    "Sidoarjo",
]

KOMODITAS_UTAMA = [
    "Beras",
    "Telur Ayam Ras",
    "Cabai Rawit Merah",
    "Bawang Merah",
    "Minyak Goreng",
]

DEFAULT_FALLBACK_PRICE: dict[str, float] = {
    "Beras": 15000.0,
    "Telur Ayam Ras": 28500.0,
    "Cabai Rawit Merah": 46000.0,
    "Bawang Merah": 36000.0,
    "Minyak Goreng": 17800.0,
}

UNIT_DIVISORS: dict[str, list[tuple[str, float]]] = {
    "kg": [
        ("250g", 4.0),
        ("500g", 2.0),
        ("1kg", 1.0),
    ],
    "liter": [
        ("500ml", 2.0),
        ("1L", 1.0),
        ("2L", 0.5),
    ],
}

SIMULATED_WARGA = [
    ("Warga Simulasi 1", "warga1@hargapantau.id", "warga123"),
    ("Warga Simulasi 2", "warga2@hargapantau.id", "warga123"),
    ("Warga Simulasi 3", "warga3@hargapantau.id", "warga123"),
    ("Warga Simulasi 4", "warga4@hargapantau.id", "warga123"),
    ("Warga Simulasi 5", "warga5@hargapantau.id", "warga123"),
]


def _auth_headers(token: str) -> dict[str, str]:
    return {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }


def login_account(
    session: requests.Session,
    base_url: str,
    email: str,
    password: str,
) -> dict[str, Any]:
    resp = session.post(
        f"{base_url}/auth/login",
        json={"email": email, "password": password},
        timeout=15,
    )
    if resp.status_code != 200:
        raise RuntimeError(
            f"Gagal login akun {email} (HTTP {resp.status_code}): {resp.text}"
        )
    return resp.json()


def ensure_simulated_warga(
    session: requests.Session,
    base_url: str,
) -> list[dict[str, Any]]:
    accounts: list[dict[str, Any]] = []
    for nama, email, password in SIMULATED_WARGA:
        reg_resp = session.post(
            f"{base_url}/auth/register",
            json={"nama": nama, "email": email, "password": password},
            timeout=15,
        )
        if reg_resp.status_code not in (201, 409):
            raise RuntimeError(
                f"Gagal registrasi {email} (HTTP {reg_resp.status_code}): {reg_resp.text}"
            )
        login_data = login_account(session, base_url, email, password)
        accounts.append(
            {
                "id": login_data["user"]["id"],
                "email": email,
                "token": login_data["access_token"],
            }
        )
    return accounts


def fetch_master_data(
    session: requests.Session,
    base_url: str,
    admin_token: str,
) -> tuple[list[dict[str, Any]], dict[str, dict[str, list[dict[str, Any]]]]]:
    headers = _auth_headers(admin_token)

    c_resp = session.get(f"{base_url}/commodities", headers=headers, timeout=15)
    c_resp.raise_for_status()
    all_commodities = c_resp.json()
    main_commodities = [c for c in all_commodities if c["nama"] in KOMODITAS_UTAMA]
    if len(main_commodities) < 5:
        raise RuntimeError(
            "Komoditas utama belum lengkap di database. Pastikan database/seed.sql sudah diimpor."
        )

    m_resp = session.get(f"{base_url}/markets", headers=headers, timeout=15)
    m_resp.raise_for_status()
    all_markets = m_resp.json()

    markets_by_area: dict[str, dict[str, list[dict[str, Any]]]] = {}
    for area in WILAYAH_BAKU:
        area_markets = [m for m in all_markets if m["wilayah"] == area]
        markets_by_area[area] = {
            "pasar_tradisional": [
                m for m in area_markets if m["jenis_tempat"] == "pasar_tradisional"
            ],
            "warung": [m for m in area_markets if m["jenis_tempat"] == "warung"],
        }

    return main_commodities, markets_by_area


def fetch_pihps_baselines(
    session: requests.Session,
    base_url: str,
    admin_token: str,
    commodities: list[dict[str, Any]],
    today: date,
) -> dict[tuple[int, str], float]:
    headers = _auth_headers(admin_token)
    baselines: dict[tuple[int, str], float] = {}

    for c in commodities:
        for area in WILAYAH_BAKU:
            resp = session.get(
                f"{base_url}/prices/compare",
                headers=headers,
                params={
                    "commodity": c["id"],
                    "area": area,
                    "date": today.isoformat(),
                },
                timeout=15,
            )
            harga_pihps = None
            if resp.status_code == 200:
                harga_pihps = resp.json().get("harga_pihps")
            baselines[(c["id"], area)] = float(
                harga_pihps or DEFAULT_FALLBACK_PRICE.get(c["nama"], 20000.0)
            )
    return baselines


def pick_unit_and_input_price(
    rng: random.Random,
    satuan_baku: str,
    harga_baku: float,
) -> tuple[str, float]:
    satuan_input, multiplier = rng.choice(UNIT_DIVISORS[satuan_baku])
    # harga_baku = harga_input * multiplier  ->  harga_input = harga_baku / multiplier
    raw_input = harga_baku / multiplier
    rounded_input = max(100.0, round(raw_input / 50.0) * 50.0)
    return satuan_input, rounded_input


def post_normal_reports(
    session: requests.Session,
    base_url: str,
    admin_token: str,
    warga_accounts: list[dict[str, Any]],
    commodities: list[dict[str, Any]],
    markets_by_area: dict[str, dict[str, list[dict[str, Any]]]],
    baselines: dict[tuple[int, str], float],
    today: date,
    total_normal: int,
    rng: random.Random,
) -> list[dict[str, Any]]:
    """Mengirim 180 laporan normal (`is_synthetic = 0`) tersebar 14 hari pada 5 komoditas x 6 wilayah."""
    results: list[dict[str, Any]] = []
    warga_daily_quota: dict[tuple[int, int], int] = {}

    pairs = [(c, area) for c in commodities for area in WILAYAH_BAKU]
    # 5 komoditas x 6 wilayah = 30 pasangan; 180 / 30 = 6 laporan per pasangan
    # Sebagian besar berada dalam 7 hari terakhir (offset 0..6) agar IQR punya >= 5 pembanding
    day_offsets_cycle = [0, 1, 2, 4, 6, 10]

    for idx in range(total_normal):
        commodity, area = pairs[idx % len(pairs)]
        slot = idx // len(pairs)
        day_offset = (
            day_offsets_cycle[slot % len(day_offsets_cycle)]
            if slot < len(day_offsets_cycle)
            else rng.randint(0, 13)
        )
        tanggal_amati = today - timedelta(days=day_offset)

        area_pool = markets_by_area[area]
        # 5 dari 6 laporan berasal dari pasar_tradisional (untuk akurasi MAPE vs PIHPS), 1 dari warung
        use_warung = (slot % 6 == 5) and bool(area_pool["warung"])
        if use_warung:
            market = rng.choice(area_pool["warung"])
            jitter = rng.uniform(1.04, 1.10)  # warung sedikit lebih tinggi
        else:
            market = rng.choice(area_pool["pasar_tradisional"])
            jitter = rng.uniform(0.94, 1.06)  # +/- 6% di sekitar harga PIHPS

        base_price = baselines[(commodity["id"], area)]
        target_price = round((base_price * jitter) / 50.0) * 50.0
        satuan_input, harga_input = pick_unit_and_input_price(
            rng, commodity["satuan_baku"], target_price
        )

        warga = warga_accounts[idx % len(warga_accounts)]
        quota_key = (warga["id"], commodity["id"])
        used_today = warga_daily_quota.get(quota_key, 0)

        # Gunakan POST /reports asli selama kuota 3/hari warga tersedia,
        # sisanya lewat POST /reports/synthetic dengan is_synthetic=False (FR-14 bypass simulasi).
        if used_today < 3:
            resp = session.post(
                f"{base_url}/reports",
                headers=_auth_headers(warga["token"]),
                json={
                    "commodity_id": commodity["id"],
                    "market_id": market["id"],
                    "harga_input": harga_input,
                    "satuan_input": satuan_input,
                    "tanggal_amati": tanggal_amati.isoformat(),
                },
                timeout=15,
            )
            if resp.status_code == 201:
                warga_daily_quota[quota_key] = used_today + 1
                results.append(resp.json())
                continue
            if resp.status_code != 429:
                raise RuntimeError(
                    f"Gagal POST /reports (HTTP {resp.status_code}): {resp.text}"
                )

        syn_resp = session.post(
            f"{base_url}/reports/synthetic",
            headers=_auth_headers(admin_token),
            json={
                "commodity_id": commodity["id"],
                "market_id": market["id"],
                "harga_input": harga_input,
                "satuan_input": satuan_input,
                "tanggal_amati": tanggal_amati.isoformat(),
                "is_synthetic": False,
                "is_anomaly_ground_truth": False,
                "user_id": warga["id"],
                "use_synthetic_baseline": False,
            },
            timeout=15,
        )
        if syn_resp.status_code != 201:
            raise RuntimeError(
                f"Gagal POST /reports/synthetic normal (HTTP {syn_resp.status_code}): {syn_resp.text}"
            )
        results.append(syn_resp.json())

    return results


def post_anomaly_reports(
    session: requests.Session,
    base_url: str,
    admin_token: str,
    warga_accounts: list[dict[str, Any]],
    commodities: list[dict[str, Any]],
    markets_by_area: dict[str, dict[str, list[dict[str, Any]]]],
    baselines: dict[tuple[int, str], float],
    today: date,
    total_anomalies: int,
    rng: random.Random,
) -> list[dict[str, Any]]:
    """Mengirim 20 laporan palsu sintetis anomali (`is_synthetic = 1`, `is_anomaly_ground_truth = 1`)."""
    headers = _auth_headers(admin_token)
    anomaly_patterns = ["kelebihan_nol", "terlalu_rendah", "terlalu_tinggi"]
    results: list[dict[str, Any]] = []

    for idx in range(total_anomalies):
        commodity = commodities[idx % len(commodities)]
        area = WILAYAH_BAKU[idx % len(WILAYAH_BAKU)]
        market = rng.choice(markets_by_area[area]["pasar_tradisional"])
        warga = warga_accounts[idx % len(warga_accounts)]
        tanggal_amati = today - timedelta(days=rng.randint(0, 3))

        base_price = baselines[(commodity["id"], area)]
        pattern = anomaly_patterns[idx % len(anomaly_patterns)]

        if pattern == "kelebihan_nol":
            anomaly_price = base_price * 10.0
        elif pattern == "terlalu_rendah":
            anomaly_price = round((base_price * rng.uniform(0.22, 0.35)) / 50.0) * 50.0
        else:
            anomaly_price = round((base_price * rng.uniform(2.1, 3.2)) / 50.0) * 50.0

        satuan_input, harga_input = pick_unit_and_input_price(
            rng, commodity["satuan_baku"], anomaly_price
        )

        resp = session.post(
            f"{base_url}/reports/synthetic",
            headers=headers,
            json={
                "commodity_id": commodity["id"],
                "market_id": market["id"],
                "harga_input": harga_input,
                "satuan_input": satuan_input,
                "tanggal_amati": tanggal_amati.isoformat(),
                "is_synthetic": True,
                "is_anomaly_ground_truth": True,
                "user_id": warga["id"],
                "use_synthetic_baseline": False,
            },
            timeout=15,
        )
        if resp.status_code != 201:
            raise RuntimeError(
                f"Gagal kirim laporan anomali #{idx + 1} (HTTP {resp.status_code}): {resp.text}"
            )
        row = resp.json()
        row["_pattern"] = pattern
        results.append(row)

    return results


def post_load_test_reports(
    session: requests.Session,
    base_url: str,
    admin_token: str,
    warga_accounts: list[dict[str, Any]],
    commodities: list[dict[str, Any]],
    markets_by_area: dict[str, dict[str, list[dict[str, Any]]]],
    baselines: dict[tuple[int, str], float],
    today: date,
    total_extra: int,
    rng: random.Random,
) -> int:
    """Menambah data beban sintetis (`is_synthetic = 1`) hingga total database ~1.000 baris."""
    headers = _auth_headers(admin_token)
    sent = 0
    for idx in range(total_extra):
        commodity = commodities[idx % len(commodities)]
        area = WILAYAH_BAKU[idx % len(WILAYAH_BAKU)]
        market = rng.choice(markets_by_area[area]["pasar_tradisional"])
        warga = warga_accounts[idx % len(warga_accounts)]
        tanggal_amati = today - timedelta(days=rng.randint(0, 13))

        base_price = baselines[(commodity["id"], area)]
        target_price = round((base_price * rng.uniform(0.95, 1.05)) / 50.0) * 50.0
        satuan_input = "1L" if commodity["satuan_baku"] == "liter" else "1kg"

        resp = session.post(
            f"{base_url}/reports/synthetic",
            headers=headers,
            json={
                "commodity_id": commodity["id"],
                "market_id": market["id"],
                "harga_input": target_price,
                "satuan_input": satuan_input,
                "tanggal_amati": tanggal_amati.isoformat(),
                "is_synthetic": True,
                "is_anomaly_ground_truth": False,
                "user_id": warga["id"],
                "use_synthetic_baseline": False,
            },
            timeout=15,
        )
        if resp.status_code != 201:
            raise RuntimeError(
                f"Gagal kirim beban uji #{idx + 1} (HTTP {resp.status_code}): {resp.text}"
            )
        sent += 1
        if sent % 200 == 0 or sent == total_extra:
            print(f"   -> Progres data beban uji kinerja: {sent}/{total_extra} baris")
    return sent


def evaluate_mape(
    session: requests.Session,
    base_url: str,
    admin_token: str,
    commodities: list[dict[str, Any]],
    today: date,
) -> tuple[float | None, list[dict[str, Any]]]:
    headers = _auth_headers(admin_token)
    pairs_result: list[dict[str, Any]] = []
    errors_pct: list[float] = []

    for c in commodities:
        for area in WILAYAH_BAKU:
            resp = session.get(
                f"{base_url}/prices/compare",
                headers=headers,
                params={
                    "commodity": c["id"],
                    "area": area,
                    "date": today.isoformat(),
                },
                timeout=15,
            )
            if resp.status_code == 200:
                data = resp.json()
                pct = data.get("selisih_persen")
                if pct is not None:
                    errors_pct.append(float(pct))
                    pairs_result.append(data)

    mape = statistics.mean(errors_pct) if errors_pct else None
    return mape, pairs_result


def benchmark_prices_endpoint(
    session: requests.Session,
    base_url: str,
    token: str,
    commodities: list[dict[str, Any]],
) -> list[float]:
    """Mengukur waktu respons (ms) GET /api/v1/prices untuk seluruh 30 kombinasi komoditas x wilayah."""
    headers = _auth_headers(token)
    latencies_ms: list[float] = []

    for c in commodities:
        for area in WILAYAH_BAKU:
            t0 = time.perf_counter()
            resp = session.get(
                f"{base_url}/prices",
                headers=headers,
                params={"commodity": c["id"], "area": area},
                timeout=15,
            )
            elapsed_ms = (time.perf_counter() - t0) * 1000.0
            resp.raise_for_status()
            latencies_ms.append(elapsed_ms)

    return latencies_ms


def print_evaluation_report(
    normal_reports: list[dict[str, Any]],
    anomaly_reports: list[dict[str, Any]],
    mape: float | None,
    mape_pairs_count: int,
    latencies_ms: list[float],
    total_rows_inserted: int,
) -> None:
    tp = sum(1 for r in anomaly_reports if r["status"] == "flagged")
    fn = sum(1 for r in anomaly_reports if r["status"] != "flagged")
    fp = sum(1 for r in normal_reports if r["status"] == "flagged")
    tn = sum(1 for r in normal_reports if r["status"] != "flagged")

    precision = (tp / (tp + fp)) if (tp + fp) > 0 else 0.0
    recall = (tp / (tp + fn)) if (tp + fn) > 0 else 0.0
    f1 = (
        (2 * precision * recall / (precision + recall))
        if (precision + recall) > 0
        else 0.0
    )

    print("\n" + "=" * 72)
    print("RINGKASAN HASIL SIMULASI & EVALUASI ILMIAH HARGAPANTAU")
    print("=" * 72)

    print(f"Total laporan normal terkirim (is_synthetic=0)   : {len(normal_reports)}")
    print(f"Total laporan anomali terkirim (is_synthetic=1)  : {len(anomaly_reports)}")
    print(f"Total seluruh baris tersimpan pada sesi ini      : {total_rows_inserted}")

    print("\n1. Evaluasi Akurasi Harga Acuan vs PIHPS (Pasar Tradisional)")
    if mape is not None:
        status_mape = "SESUAI HIPOTESIS (<= 15%)" if mape <= 15.0 else "DI ATAS 15%"
        print(f"   - Jumlah pasangan komoditas x wilayah terukur : {mape_pairs_count}")
        print(f"   - MAPE                                        : {mape:.2f}% [{status_mape}]")
    else:
        print("   - MAPE tidak dapat dihitung (data PIHPS atau laporan pasar tradisional kosong).")

    print("\n2. Evaluasi Deteksi Anomali IQR R-7 (Confusion Matrix pada 200 Laporan)")
    print(f"   - True Positive  (TP - anomali terdeteksi flagged) : {tp}")
    print(f"   - False Negative (FN - anomali lolos valid)        : {fn}")
    print(f"   - False Positive (FP - normal salah ditandai)      : {fp}")
    print(f"   - True Negative  (TN - normal lolos valid)         : {tn}")
    print(f"   - Precision                                        : {precision * 100:.2f}%")
    status_recall = "TERCAPAI (>= 80%)" if recall >= 0.80 else "BELUM TERCAPAI (< 80%)"
    print(f"   - Recall                                           : {recall * 100:.2f}% [{status_recall}]")
    print(f"   - F1-Score                                         : {f1 * 100:.2f}%")

    if latencies_ms:
        sorted_ms = sorted(latencies_ms)
        mean_ms = statistics.mean(sorted_ms)
        median_ms = statistics.median(sorted_ms)
        p95_idx = min(len(sorted_ms) - 1, int(len(sorted_ms) * 0.95))
        p95_ms = sorted_ms[p95_idx]
        status_perf = "LULUS (< 2000 ms)" if mean_ms < 2000.0 else "MELEBIHI 2000 ms"

        print("\n3. Pengujian Kinerja Endpoint GET /api/v1/prices (~1.000 Baris)")
        print(f"   - Jumlah request uji : {len(sorted_ms)} kombinasi komoditas x wilayah")
        print(f"   - Min                : {sorted_ms[0]:.2f} ms")
        print(f"   - Rata-rata (Mean)   : {mean_ms:.2f} ms [{status_perf}]")
        print(f"   - Median (P50)       : {median_ms:.2f} ms")
        print(f"   - P95                : {p95_ms:.2f} ms")
        print(f"   - Max                : {sorted_ms[-1]:.2f} ms")

    print("=" * 72)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generator data sintetis & benchmark kinerja REST API HargaPantau."
    )
    parser.add_argument(
        "--base-url",
        default=DEFAULT_BASE_URL,
        help=f"Base URL REST API lokal (default: {DEFAULT_BASE_URL})",
    )
    parser.add_argument(
        "--normal-count",
        type=int,
        default=180,
        help="Jumlah laporan normal is_synthetic=0 (default: 180)",
    )
    parser.add_argument(
        "--anomaly-count",
        type=int,
        default=20,
        help="Jumlah laporan anomali is_synthetic=1 (default: 20)",
    )
    parser.add_argument(
        "--target-total-rows",
        type=int,
        default=1000,
        help="Target total baris untuk uji kinerja GET /prices (default: 1000)",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=42,
        help="Seed random untuk hasil simulasi yang dapat direproduksi (default: 42)",
    )
    parser.add_argument(
        "--skip-load-test",
        action="store_true",
        help="Lewati penambahan ~800 baris beban uji kinerja (tetap mengukur waktu respons).",
    )
    args = parser.parse_args()

    rng = random.Random(args.seed)
    today = date.today()
    session = requests.Session()

    print(f"[1/6] Menghubungi backend lokal di {args.base_url} ...")
    admin_login = login_account(session, args.base_url, "admin@hargapantau.id", "admin123")
    admin_token = admin_login["access_token"]
    warga_accounts = ensure_simulated_warga(session, args.base_url)
    print(f"   -> Login admin OK & {len(warga_accounts)} akun warga simulasi siap.")

    print("[2/6] Memuat master komoditas, pasar/warung, dan harga referensi PIHPS ...")
    commodities, markets_by_area = fetch_master_data(session, args.base_url, admin_token)
    baselines = fetch_pihps_baselines(session, args.base_url, admin_token, commodities, today)
    print(f"   -> {len(commodities)} komoditas utama dan 6 wilayah baku termuat.")

    print(f"[3/6] Mengirim {args.normal_count} laporan normal (is_synthetic=0, 14 hari terakhir) ...")
    normal_reports = post_normal_reports(
        session=session,
        base_url=args.base_url,
        admin_token=admin_token,
        warga_accounts=warga_accounts,
        commodities=commodities,
        markets_by_area=markets_by_area,
        baselines=baselines,
        today=today,
        total_normal=args.normal_count,
        rng=rng,
    )
    print(f"   -> {len(normal_reports)} laporan normal berhasil dikirim.")

    print(f"[4/6] Mengirim {args.anomaly_count} laporan palsu anomali (is_synthetic=1) ...")
    anomaly_reports = post_anomaly_reports(
        session=session,
        base_url=args.base_url,
        admin_token=admin_token,
        warga_accounts=warga_accounts,
        commodities=commodities,
        markets_by_area=markets_by_area,
        baselines=baselines,
        today=today,
        total_anomalies=args.anomaly_count,
        rng=rng,
    )
    print(f"   -> {len(anomaly_reports)} laporan anomali berhasil dikirim.")

    mape, mape_pairs = evaluate_mape(session, args.base_url, admin_token, commodities, today)

    extra_rows = 0
    if not args.skip_load_test:
        extra_needed = max(0, args.target_total_rows - len(normal_reports) - len(anomaly_reports))
        print(
            f"[5/6] Menambah {extra_needed} baris beban sintetis hingga total ~{args.target_total_rows} baris ..."
        )
        extra_rows = post_load_test_reports(
            session=session,
            base_url=args.base_url,
            admin_token=admin_token,
            warga_accounts=warga_accounts,
            commodities=commodities,
            markets_by_area=markets_by_area,
            baselines=baselines,
            today=today,
            total_extra=extra_needed,
            rng=rng,
        )
    else:
        print("[5/6] Melewati penambahan baris beban uji (--skip-load-test).")

    print("[6/6] Mengukur waktu respons endpoint GET /api/v1/prices ...")
    latencies_ms = benchmark_prices_endpoint(
        session=session,
        base_url=args.base_url,
        token=warga_accounts[0]["token"],
        commodities=commodities,
    )

    total_inserted = len(normal_reports) + len(anomaly_reports) + extra_rows
    print_evaluation_report(
        normal_reports=normal_reports,
        anomaly_reports=anomaly_reports,
        mape=mape,
        mape_pairs_count=len(mape_pairs),
        latencies_ms=latencies_ms,
        total_rows_inserted=total_inserted,
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except requests.RequestException as err:
        print(
            f"\n[ERROR] Gagal menghubungi API lokal ({err}). "
            "Pastikan MySQL XAMPP dan backend FastAPI (http://127.0.0.1:8000) sudah berjalan.",
            file=sys.stderr,
        )
        raise SystemExit(1)
    except Exception as err:
        print(f"\n[ERROR] {err}", file=sys.stderr)
        raise SystemExit(1)
