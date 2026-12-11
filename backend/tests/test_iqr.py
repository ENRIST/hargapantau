"""Unit test untuk kuartil R-7, IQR, aturan cold-start 40%, limit 3/hari, dan moderasi."""

from datetime import date, timedelta
from decimal import Decimal

import pytest
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.controllers import report_controller
from app.models import PriceReport, ReferencePrice
from app.schemas.report import (
    ReportCreateRequest,
    ReportModerateRequest,
    SyntheticReportCreateRequest,
)
from app.services.iqr_service import (
    calculate_iqr_bounds,
    calculate_median,
    calculate_percentile_r7,
    evaluate_price_anomaly,
    get_comparator_prices,
)
from app.services.pihps_service import PihpsLookupResult


def test_percentile_r7_and_median_accuracy() -> None:
    # Dataset 6 elemen: [10, 20, 30, 40, 50, 60]
    # R-7: h(0.25) = 5*0.25 = 1.25 -> 20 + 0.25*(30-20) = 22.5
    #      h(0.50) = 5*0.50 = 2.50 -> 30 + 0.50*(40-30) = 35.0
    #      h(0.75) = 5*0.75 = 3.75 -> 40 + 0.75*(50-40) = 47.5
    data = [10, 20, 30, 40, 50, 60]
    assert calculate_percentile_r7(data, 0.25) == pytest.approx(22.5)
    assert calculate_percentile_r7(data, 0.50) == pytest.approx(35.0)
    assert calculate_percentile_r7(data, 0.75) == pytest.approx(47.5)
    assert calculate_median(data) == 35.0

    # Dataset ganjil 5 elemen: [14000, 14500, 15000, 15500, 16000]
    odd = [16000, 14000, 15000, 14500, 15500]
    bounds = calculate_iqr_bounds(odd)
    assert bounds.q1 == 14500.0
    assert bounds.median == 15000.0
    assert bounds.q3 == 15500.0
    assert bounds.iqr == 1000.0
    assert bounds.lower_bound == 13000.0
    assert bounds.upper_bound == 17000.0


def test_iqr_evaluation_normal_and_outliers() -> None:
    # Q1=14500, Q3=15500, IQR=1000 -> batas [13000, 17000]
    comparators = [14000, 14500, 15000, 15500, 16000]

    res_normal = evaluate_price_anomaly(Decimal("15200"), comparators, pihps_result=None)
    assert res_normal.status == "valid"
    assert res_normal.flag_reason is None
    assert res_normal.metode == "iqr"

    res_boundary = evaluate_price_anomaly(Decimal("17000"), comparators, pihps_result=None)
    assert res_boundary.status == "valid"

    res_high = evaluate_price_anomaly(Decimal("25000"), comparators, pihps_result=None)
    assert res_high.status == "flagged"
    assert res_high.flag_reason is not None
    assert "batas atas" in res_high.flag_reason

    res_low = evaluate_price_anomaly(Decimal("9000"), comparators, pihps_result=None)
    assert res_low.status == "flagged"
    assert res_low.flag_reason is not None
    assert "batas bawah" in res_low.flag_reason


def test_cold_start_40_percent_pihps_rule() -> None:
    few_comparators = [14800, 15000, 15200]  # < 5 -> cold-start
    pihps = PihpsLookupResult(
        harga_pihps=Decimal("15000.00"),
        tanggal_rujukan=date(2026, 12, 11),
        is_fallback=False,
    )

    # Tepat 40% di atas (21.000) -> masih valid (aturan > 40%)
    res_exact_40 = evaluate_price_anomaly(Decimal("21000"), few_comparators, pihps_result=pihps)
    assert res_exact_40.status == "valid"
    assert res_exact_40.metode == "cold_start_pihps"

    # > 40% di atas (22.000, selisih 46.7%) -> flagged
    res_above_40 = evaluate_price_anomaly(Decimal("22000"), few_comparators, pihps_result=pihps)
    assert res_above_40.status == "flagged"
    assert res_above_40.flag_reason is not None
    assert "cold-start" in res_above_40.flag_reason

    # > 40% di bawah (8.000, selisih 46.7%) -> flagged
    res_below_40 = evaluate_price_anomaly(Decimal("8000"), few_comparators, pihps_result=pihps)
    assert res_below_40.status == "flagged"

    # PIHPS kosong & pembanding < 5 -> valid
    res_no_pihps = evaluate_price_anomaly(Decimal("99000"), few_comparators, pihps_result=None)
    assert res_no_pihps.status == "valid"
    assert res_no_pihps.flag_reason is None
    assert res_no_pihps.metode == "cold_start_tanpa_pihps"


def test_comparator_pool_excludes_synthetic_flagged_rejected_and_old(
    db_session: Session,
    seeded_master: dict,
) -> None:
    today = date.today()
    warga = seeded_master["warga"]
    beras = seeded_master["beras"]
    pasar = seeded_master["pasar_pusat"]
    pasar_sda = seeded_master["pasar_sidoarjo"]

    rows = [
        # 2 valid & approved asli dalam 7 hari (harus masuk)
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("15000"), satuan_input="1kg", harga=Decimal("15000"),
            tanggal_amati=today, status="valid", is_synthetic=False,
        ),
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("15500"), satuan_input="1kg", harga=Decimal("15500"),
            tanggal_amati=today - timedelta(days=2), status="approved", is_synthetic=False,
        ),
        # Sintetis (harus diabaikan)
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("50000"), satuan_input="1kg", harga=Decimal("50000"),
            tanggal_amati=today, status="valid", is_synthetic=True,
        ),
        # Flagged & rejected (harus diabaikan)
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("90000"), satuan_input="1kg", harga=Decimal("90000"),
            tanggal_amati=today, status="flagged", is_synthetic=False,
        ),
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("1000"), satuan_input="1kg", harga=Decimal("1000"),
            tanggal_amati=today, status="rejected", is_synthetic=False,
        ),
        # Lebih dari 7 hari lalu (harus diabaikan)
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("12000"), satuan_input="1kg", harga=Decimal("12000"),
            tanggal_amati=today - timedelta(days=9), status="valid", is_synthetic=False,
        ),
        # Wilayah berbeda (harus diabaikan)
        PriceReport(
            user_id=warga.id, commodity_id=beras.id, market_id=pasar_sda.id,
            harga_input=Decimal("14000"), satuan_input="1kg", harga=Decimal("14000"),
            tanggal_amati=today, status="valid", is_synthetic=False,
        ),
    ]
    db_session.add_all(rows)
    db_session.commit()

    comparators = get_comparator_prices(
        db=db_session,
        commodity_id=beras.id,
        wilayah="Surabaya Pusat",
        reference_date=today,
        include_synthetic=False,
    )
    assert comparators == [15000.0, 15500.0]


def test_daily_report_limit_429_and_moderation_flow(
    db_session: Session,
    seeded_master: dict,
) -> None:
    today = date.today()
    admin = seeded_master["admin"]
    warga = seeded_master["warga"]
    beras = seeded_master["beras"]
    pasar = seeded_master["pasar_pusat"]

    # Seed PIHPS agar cold-start 40% aktif
    db_session.add(
        ReferencePrice(
            commodity_id=beras.id,
            wilayah="Surabaya Pusat",
            tanggal=today,
            harga_pihps=Decimal("15000.00"),
        )
    )
    db_session.commit()

    # Kirim 3 laporan warga (laporan ke-3 ekstrem agar flagged)
    r1 = report_controller.create_report(
        ReportCreateRequest(
            commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("7500"), satuan_input="500g", tanggal_amati=today,
        ),
        db=db_session,
        current_user=warga,
    )
    assert r1.harga == 15000.0 and r1.status == "valid"

    r2 = report_controller.create_report(
        ReportCreateRequest(
            commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("3800"), satuan_input="250g", tanggal_amati=today,
        ),
        db=db_session,
        current_user=warga,
    )
    assert r2.harga == 15200.0 and r2.status == "valid"

    r3 = report_controller.create_report(
        ReportCreateRequest(
            commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("30000"), satuan_input="1kg", tanggal_amati=today,
        ),
        db=db_session,
        current_user=warga,
    )
    assert r3.status == "flagged" and r3.flag_reason is not None

    # Laporan ke-4 pada hari & komoditas sama -> HTTP 429
    with pytest.raises(HTTPException) as exc_info:
        report_controller.create_report(
            ReportCreateRequest(
                commodity_id=beras.id, market_id=pasar.id,
                harga_input=Decimal("15000"), satuan_input="1kg", tanggal_amati=today,
            ),
            db=db_session,
            current_user=warga,
        )
    assert exc_info.value.status_code == 429

    # Endpoint sintetis admin dapat melewati limit harian dan menjalankan evaluasi IQR/cold-start
    syn = report_controller.create_synthetic_report(
        SyntheticReportCreateRequest(
            commodity_id=beras.id, market_id=pasar.id,
            harga_input=Decimal("45000"), satuan_input="1kg", tanggal_amati=today,
            is_synthetic=True, is_anomaly_ground_truth=True,
        ),
        db=db_session,
        admin_user=admin,
    )
    assert syn.is_synthetic is True
    assert syn.is_anomaly_ground_truth is True
    assert syn.status == "flagged"

    # Antrean moderasi admin (default tanpa sintetis -> 1 laporan warga flagged)
    queue = report_controller.list_flagged_reports(db=db_session, include_synthetic=False)
    assert len(queue) == 1
    assert queue[0].id == r3.id
    assert queue[0].sebaran_pembanding.harga_pihps == 15000.0

    # Admin menolak laporan r3
    moderated = report_controller.moderate_report(
        report_id=r3.id,
        payload=ReportModerateRequest(status="rejected"),
        db=db_session,
        admin_user=admin,
    )
    assert moderated.status == "rejected"
    assert moderated.reviewed_by == admin.id
