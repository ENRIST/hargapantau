"""Router analisis harga acuan, tren harian, dan perbandingan PIHPS: /api/v1/prices/*."""

from datetime import date

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.controllers import price_controller
from app.core.database import get_db
from app.core.security import get_current_user
from app.models.user import User
from app.schemas.price import (
    PihpsComparisonResponse,
    PriceSummaryResponse,
    PriceTrendResponse,
)

router = APIRouter(prefix="/prices", tags=["Harga Acuan & PIHPS"])


@router.get(
    "",
    response_model=PriceSummaryResponse,
    status_code=status.HTTP_200_OK,
    summary="Ringkasan harga acuan 7 hari (median, min, max, jumlah laporan)",
)
def get_price_summary(
    commodity: int = Query(..., gt=0, description="ID komoditas."),
    area: str = Query(..., description="Wilayah baku (mis. 'Surabaya Pusat', 'Sidoarjo')."),
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> PriceSummaryResponse:
    return price_controller.get_prices(
        db=db,
        commodity_id=commodity,
        area=area,
    )


@router.get(
    "/trend",
    response_model=PriceTrendResponse,
    status_code=status.HTTP_200_OK,
    summary="Grafik tren median harian periode 7 atau 14 hari",
)
def get_price_trend(
    commodity: int = Query(..., gt=0, description="ID komoditas."),
    area: str = Query(..., description="Wilayah baku."),
    days: int = Query(default=7, description="Jumlah hari periode tren (7 atau 14)."),
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> PriceTrendResponse:
    return price_controller.get_trend(
        db=db,
        commodity_id=commodity,
        area=area,
        days=days,
    )


@router.get(
    "/compare",
    response_model=PihpsComparisonResponse,
    status_code=status.HTTP_200_OK,
    summary="Bandingkan median pasar tradisional terhadap referensi PIHPS (+ fallback hari kerja)",
)
def compare_prices_with_pihps(
    commodity: int = Query(..., gt=0, description="ID komoditas."),
    area: str = Query(..., description="Wilayah baku."),
    target_date: date | None = Query(
        default=None,
        alias="date",
        description="Tanggal perbandingan (YYYY-MM-DD). Default: hari ini.",
    ),
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
) -> PihpsComparisonResponse:
    return price_controller.get_compare(
        db=db,
        commodity_id=commodity,
        area=area,
        target_date=target_date,
    )
