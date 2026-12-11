"""Service perhitungan harga acuan (median 7 hari) dan grafik tren harian (7/14 hari)."""

from collections import defaultdict
from datetime import date, datetime, timedelta

from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.commodity import Commodity
from app.models.market import Market
from app.models.price_report import PriceReport
from app.schemas.price import PriceSummaryResponse, PriceTrendResponse, TrendPointResponse
from app.services.iqr_service import calculate_median

MIN_REPORTS_FOR_SUFFICIENT_DATA = 3


def get_price_summary(
    db: Session,
    commodity: Commodity,
    wilayah: str,
    today: date | None = None,
) -> PriceSummaryResponse:
    """Menghitung median, min, max, dan jumlah laporan 7 hari terakhir (FR-20 s.d. FR-23).

    Selalu mengabaikan laporan berstatus `flagged`, `rejected`, dan `is_synthetic = 1`.
    """
    ref_today = today or date.today()
    window_start = ref_today - timedelta(days=7)

    stmt = (
        select(PriceReport.harga, PriceReport.created_at)
        .join(Market, PriceReport.market_id == Market.id)
        .where(
            PriceReport.commodity_id == commodity.id,
            Market.wilayah == wilayah,
            PriceReport.status.in_(("valid", "approved")),
            PriceReport.is_synthetic.is_(False),
            PriceReport.tanggal_amati >= window_start,
            PriceReport.tanggal_amati <= ref_today,
        )
        .order_by(PriceReport.harga.asc())
    )
    rows = db.execute(stmt).all()

    prices = [float(row[0]) for row in rows]
    timestamps = [row[1] for row in rows if row[1] is not None]
    jumlah_laporan = len(prices)
    data_belum_cukup = jumlah_laporan < MIN_REPORTS_FOR_SUFFICIENT_DATA

    median_val: float | None = None
    min_val: float | None = None
    max_val: float | None = None
    last_updated: datetime | None = max(timestamps) if timestamps else None

    if prices:
        median_val = calculate_median(prices)
        min_val = round(min(prices), 2)
        max_val = round(max(prices), 2)

    return PriceSummaryResponse(
        commodity_id=commodity.id,
        commodity_nama=commodity.nama,
        satuan_baku=commodity.satuan_baku,
        wilayah=wilayah,
        periode_hari=7,
        median=median_val,
        min_harga=min_val,
        max_harga=max_val,
        jumlah_laporan=jumlah_laporan,
        data_belum_cukup=data_belum_cukup,
        peringatan="Data belum cukup" if data_belum_cukup else None,
        terakhir_diperbarui=last_updated,
    )


def get_price_trend(
    db: Session,
    commodity: Commodity,
    wilayah: str,
    days: int = 7,
    today: date | None = None,
) -> PriceTrendResponse:
    """Menghitung seri tren median harian selama 7 atau 14 hari terakhir (FR-22).

    Selalu mengabaikan laporan berstatus `flagged`, `rejected`, dan `is_synthetic = 1`.
    """
    if days not in (7, 14):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Parameter 'days' hanya mendukung nilai 7 atau 14 hari.",
        )

    ref_today = today or date.today()
    start_date = ref_today - timedelta(days=days - 1)

    stmt = (
        select(PriceReport.tanggal_amati, PriceReport.harga)
        .join(Market, PriceReport.market_id == Market.id)
        .where(
            PriceReport.commodity_id == commodity.id,
            Market.wilayah == wilayah,
            PriceReport.status.in_(("valid", "approved")),
            PriceReport.is_synthetic.is_(False),
            PriceReport.tanggal_amati >= start_date,
            PriceReport.tanggal_amati <= ref_today,
        )
        .order_by(PriceReport.tanggal_amati.asc(), PriceReport.harga.asc())
    )
    rows = db.execute(stmt).all()

    grouped: dict[date, list[float]] = defaultdict(list)
    for tgl, harga in rows:
        grouped[tgl].append(float(harga))

    points: list[TrendPointResponse] = []
    for offset in range(days):
        current_day = start_date + timedelta(days=offset)
        day_prices = grouped.get(current_day, [])
        if day_prices:
            points.append(
                TrendPointResponse(
                    tanggal=current_day,
                    median=calculate_median(day_prices),
                    min_harga=round(min(day_prices), 2),
                    max_harga=round(max(day_prices), 2),
                    jumlah_laporan=len(day_prices),
                )
            )
        else:
            points.append(
                TrendPointResponse(
                    tanggal=current_day,
                    median=None,
                    min_harga=None,
                    max_harga=None,
                    jumlah_laporan=0,
                )
            )

    return PriceTrendResponse(
        commodity_id=commodity.id,
        commodity_nama=commodity.nama,
        satuan_baku=commodity.satuan_baku,
        wilayah=wilayah,
        days=days,
        data=points,
    )
