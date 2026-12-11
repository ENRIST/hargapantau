"""Controller analisis harga acuan, tren harian, dan perbandingan PIHPS."""

from datetime import date

from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.core.config import WILAYAH_BAKU
from app.models.commodity import Commodity
from app.schemas.price import (
    PihpsComparisonResponse,
    PriceSummaryResponse,
    PriceTrendResponse,
)
from app.services.pihps_service import compare_with_pihps
from app.services.price_service import get_price_summary, get_price_trend
from app.services.unit_converter import validate_observation_date


def _resolve_commodity_and_area(
    db: Session,
    commodity_id: int,
    area: str,
) -> tuple[Commodity, str]:
    cleaned_area = area.strip()
    if cleaned_area not in WILAYAH_BAKU:
        daftar_wilayah = ", ".join(WILAYAH_BAKU)
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=(
                f"Wilayah '{cleaned_area}' tidak valid. "
                f"Pilihan wilayah baku: {daftar_wilayah}."
            ),
        )

    commodity = db.get(Commodity, commodity_id)
    if commodity is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Komoditas tidak ditemukan.",
        )

    return commodity, cleaned_area


def get_prices(
    db: Session,
    commodity_id: int,
    area: str,
) -> PriceSummaryResponse:
    """Mengambil ringkasan harga acuan (median, min, max, jumlah laporan 7 hari)."""
    commodity, cleaned_area = _resolve_commodity_and_area(
        db=db,
        commodity_id=commodity_id,
        area=area,
    )
    return get_price_summary(db=db, commodity=commodity, wilayah=cleaned_area)


def get_trend(
    db: Session,
    commodity_id: int,
    area: str,
    days: int = 7,
) -> PriceTrendResponse:
    """Mengambil data grafik tren median harian untuk 7 atau 14 hari terakhir."""
    commodity, cleaned_area = _resolve_commodity_and_area(
        db=db,
        commodity_id=commodity_id,
        area=area,
    )
    return get_price_trend(db=db, commodity=commodity, wilayah=cleaned_area, days=days)


def get_compare(
    db: Session,
    commodity_id: int,
    area: str,
    target_date: date | None = None,
) -> PihpsComparisonResponse:
    """Membandingkan median pasar tradisional terhadap harga resmi PIHPS (+ fallback hari kerja)."""
    commodity, cleaned_area = _resolve_commodity_and_area(
        db=db,
        commodity_id=commodity_id,
        area=area,
    )
    ref_date = target_date or date.today()
    validate_observation_date(tanggal_amati=ref_date)
    return compare_with_pihps(
        db=db,
        commodity=commodity,
        wilayah=cleaned_area,
        target_date=ref_date,
    )
