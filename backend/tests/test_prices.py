"""Unit test untuk ringkasan harga (median/min/max), tren 7/14 hari, dan fallback PIHPS."""

from datetime import date, timedelta
from decimal import Decimal

import pytest
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.models import PriceReport, ReferencePrice
from app.services.pihps_service import (
    calculate_pihps_difference,
    compare_with_pihps,
    get_latest_pihps_price,
)
from app.services.price_service import get_price_summary, get_price_trend


def test_price_summary_ignores_flagged_rejected_synthetic_and_flags_under_3(
    db_session: Session,
    seeded_master: dict,
) -> None:
    today = date(2026, 12, 11)
    warga = seeded_master["warga"]
    beras = seeded_master["beras"]
    pasar = seeded_master["pasar_pusat"]

    # Hanya 2 laporan valid/approved asli + berbagai noise (flagged/rejected/synthetic/old)
    db_session.add_all(
        [
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("14800"), satuan_input="1kg", harga=Decimal("14800"),
                tanggal_amati=today, status="valid", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("15200"), satuan_input="1kg", harga=Decimal("15200"),
                tanggal_amati=today - timedelta(days=1), status="approved", is_synthetic=False,
            ),
            # Noise yang wajib diabaikan
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("50000"), satuan_input="1kg", harga=Decimal("50000"),
                tanggal_amati=today, status="flagged", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("1000"), satuan_input="1kg", harga=Decimal("1000"),
                tanggal_amati=today, status="rejected", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("99000"), satuan_input="1kg", harga=Decimal("99000"),
                tanggal_amati=today, status="valid", is_synthetic=True,
            ),
        ]
    )
    db_session.commit()

    summary_under_3 = get_price_summary(
        db=db_session, commodity=beras, wilayah="Surabaya Pusat", today=today
    )
    assert summary_under_3.jumlah_laporan == 2
    assert summary_under_3.median == 15000.0
    assert summary_under_3.min_harga == 14800.0
    assert summary_under_3.max_harga == 15200.0
    assert summary_under_3.data_belum_cukup is True
    assert summary_under_3.peringatan == "Data belum cukup"

    # Tambah laporan ke-3 -> flag data_belum_cukup menjadi False
    db_session.add(
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("15600"), satuan_input="1kg", harga=Decimal("15600"),
            tanggal_amati=today, status="valid", is_synthetic=False,
        )
    )
    db_session.commit()

    summary_enough = get_price_summary(
        db=db_session, commodity=beras, wilayah="Surabaya Pusat", today=today
    )
    assert summary_enough.jumlah_laporan == 3
    assert summary_enough.median == 15200.0
    assert summary_enough.data_belum_cukup is False
    assert summary_enough.peringatan is None


def test_price_trend_7_and_14_days(
    db_session: Session,
    seeded_master: dict,
) -> None:
    today = date(2026, 12, 11)
    warga = seeded_master["warga"]
    beras = seeded_master["beras"]
    pasar = seeded_master["pasar_pusat"]

    db_session.add_all(
        [
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("15000"), satuan_input="1kg", harga=Decimal("15000"),
                tanggal_amati=today, status="valid", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("15400"), satuan_input="1kg", harga=Decimal("15400"),
                tanggal_amati=today, status="approved", is_synthetic=False,
            ),
            # Sintetis tidak boleh masuk tren publik
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("88000"), satuan_input="1kg", harga=Decimal("88000"),
                tanggal_amati=today, status="valid", is_synthetic=True,
            ),
            # Data 10 hari lalu (hanya muncul di tren 14 hari)
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("14600"), satuan_input="1kg", harga=Decimal("14600"),
                tanggal_amati=today - timedelta(days=10), status="valid", is_synthetic=False,
            ),
        ]
    )
    db_session.commit()

    trend_7 = get_price_trend(db_session, beras, "Surabaya Pusat", days=7, today=today)
    assert len(trend_7.data) == 7
    assert trend_7.data[-1].tanggal == today
    assert trend_7.data[-1].median == 15200.0
    assert trend_7.data[-1].jumlah_laporan == 2

    trend_14 = get_price_trend(db_session, beras, "Surabaya Pusat", days=14, today=today)
    assert len(trend_14.data) == 14
    ten_days_ago_point = [pt for pt in trend_14.data if pt.tanggal == today - timedelta(days=10)][0]
    assert ten_days_ago_point.median == 14600.0
    assert ten_days_ago_point.jumlah_laporan == 1

    with pytest.raises(HTTPException) as exc_info:
        get_price_trend(db_session, beras, "Surabaya Pusat", days=30, today=today)
    assert exc_info.value.status_code == 400


def test_pihps_comparison_filters_only_pasar_tradisional_and_weekend_fallback(
    db_session: Session,
    seeded_master: dict,
) -> None:
    # Jumat 2026-12-11 (hari kerja ada PIHPS), Minggu 2026-12-13 (akhir pekan -> fallback ke Jumat)
    jumat = date(2026, 12, 11)
    minggu = date(2026, 12, 13)
    warga = seeded_master["warga"]
    beras = seeded_master["beras"]
    pasar = seeded_master["pasar_pusat"]
    warung = seeded_master["warung_pusat"]
    swalayan = seeded_master["swalayan_pusat"]

    db_session.add(
        ReferencePrice(
            commodity_id=beras.id,
            wilayah="Surabaya Pusat",
            tanggal=jumat,
            harga_pihps=Decimal("15000.00"),
        )
    )
    db_session.add_all(
        [
            # Laporan pasar tradisional (harus dihitung -> median = 15750)
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("15500"), satuan_input="1kg", harga=Decimal("15500"),
                tanggal_amati=jumat, status="valid", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("16000"), satuan_input="1kg", harga=Decimal("16000"),
                tanggal_amati=minggu, status="approved", is_synthetic=False,
            ),
            # Laporan warung & swalayan (wajib diabaikan pada perbandingan PIHPS FR-42)
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=warung.id,
                harga_input=Decimal("22000"), satuan_input="1kg", harga=Decimal("22000"),
                tanggal_amati=minggu, status="valid", is_synthetic=False,
            ),
            PriceReport(
                user_id=warga.id, commodity_id=beras.id, market_id=swalayan.id,
                harga_input=Decimal("25000"), satuan_input="1kg", harga=Decimal("25000"),
                tanggal_amati=minggu, status="valid", is_synthetic=False,
            ),
        ]
    )
    db_session.commit()

    # Cek lookup exact pada hari kerja
    exact = get_latest_pihps_price(db_session, beras.id, "Surabaya Pusat", jumat)
    assert exact is not None
    assert exact.tanggal_rujukan == jumat
    assert exact.is_fallback is False

    # Cek perbandingan pada hari Minggu -> fallback ke Jumat + hanya pasar_tradisional
    comp = compare_with_pihps(db_session, beras, "Surabaya Pusat", target_date=minggu)
    assert comp.jumlah_laporan_pasar_tradisional == 2
    assert comp.median_aplikasi == 15750.0
    assert comp.harga_pihps == 15000.0
    assert comp.tanggal_rujukan_pihps == jumat
    assert comp.is_fallback is True
    assert comp.selisih_nominal == 750.0
    assert comp.selisih_persen == 5.0
    assert comp.catatan is not None and jumat.isoformat() in comp.catatan

    # Verifikasi rumus selisih langsung
    nom, pct = calculate_pihps_difference(14250, 15000)
    assert nom == -750.0 and pct == 5.0
