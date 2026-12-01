"""Router master komoditas: /api/v1/commodities/* (FR-11, FR-50, FR-52)."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.controllers import master_controller
from app.core.database import get_db
from app.core.security import get_current_user, require_admin
from app.models.user import User
from app.schemas.master import CommodityCreate, CommodityResponse, CommodityUpdate

router = APIRouter(prefix="/commodities", tags=["Master Komoditas"])


@router.get(
    "",
    response_model=list[CommodityResponse],
    status_code=status.HTTP_200_OK,
    summary="Daftar komoditas aktif beserta opsi satuan",
)
def get_commodities(
    include_inactive: bool = Query(
        default=False,
        description="Tampilkan komoditas nonaktif (hanya berlaku untuk role admin).",
    ),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> list[CommodityResponse]:
    return master_controller.list_commodities(
        db=db,
        current_user=current_user,
        include_inactive=include_inactive,
    )


@router.post(
    "",
    response_model=CommodityResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Tambah komoditas baru (Admin)",
)
def create_commodity(
    payload: CommodityCreate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> CommodityResponse:
    return master_controller.create_commodity(payload=payload, db=db)


@router.put(
    "/{commodity_id}",
    response_model=CommodityResponse,
    status_code=status.HTTP_200_OK,
    summary="Ubah data komoditas (Admin)",
)
def update_commodity(
    commodity_id: int,
    payload: CommodityUpdate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> CommodityResponse:
    return master_controller.update_commodity(
        commodity_id=commodity_id,
        payload=payload,
        db=db,
    )


@router.delete(
    "/{commodity_id}",
    status_code=status.HTTP_200_OK,
    summary="Nonaktifkan komoditas / soft delete (Admin)",
)
def delete_commodity(
    commodity_id: int,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> dict:
    return master_controller.soft_delete_commodity(
        commodity_id=commodity_id,
        db=db,
    )
