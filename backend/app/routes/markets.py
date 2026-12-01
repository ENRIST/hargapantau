"""Router master pasar & lokasi: /api/v1/markets/* (FR-11, FR-51, FR-52)."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.controllers import master_controller
from app.core.database import get_db
from app.core.security import get_current_user, require_admin
from app.models.user import User
from app.schemas.master import MarketCreate, MarketResponse, MarketUpdate

router = APIRouter(prefix="/markets", tags=["Master Pasar & Lokasi"])


@router.get(
    "",
    response_model=list[MarketResponse],
    status_code=status.HTTP_200_OK,
    summary="Daftar pasar/lokasi aktif (opsional filter ?area=)",
)
def get_markets(
    area: str | None = Query(
        default=None,
        description="Filter berdasarkan wilayah baku (mis. 'Surabaya Pusat', 'Sidoarjo').",
    ),
    jenis_tempat: str | None = Query(
        default=None,
        description="Filter opsional jenis tempat ('pasar_tradisional', 'warung', 'swalayan').",
    ),
    include_inactive: bool = Query(
        default=False,
        description="Tampilkan lokasi nonaktif (hanya berlaku untuk role admin).",
    ),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[MarketResponse]:
    return master_controller.list_markets(
        db=db,
        current_user=current_user,
        area=area,
        jenis_tempat=jenis_tempat,
        include_inactive=include_inactive,
    )


@router.post(
    "",
    response_model=MarketResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Tambah pasar atau lokasi baru (Admin)",
)
def create_market(
    payload: MarketCreate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> MarketResponse:
    return master_controller.create_market(payload=payload, db=db)


@router.put(
    "/{market_id}",
    response_model=MarketResponse,
    status_code=status.HTTP_200_OK,
    summary="Ubah data pasar atau lokasi (Admin)",
)
def update_market(
    market_id: int,
    payload: MarketUpdate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> MarketResponse:
    return master_controller.update_market(
        market_id=market_id,
        payload=payload,
        db=db,
    )


@router.delete(
    "/{market_id}",
    status_code=status.HTTP_200_OK,
    summary="Nonaktifkan pasar atau lokasi / soft delete (Admin)",
)
def delete_market(
    market_id: int,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> dict:
    return master_controller.soft_delete_market(
        market_id=market_id,
        db=db,
    )
