"""Controller master data komoditas dan pasar/lokasi (FR-50 s.d. FR-52)."""

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import JENIS_TEMPAT_VALID, WILAYAH_BAKU
from app.models.commodity import Commodity
from app.models.market import Market
from app.models.user import User
from app.schemas.master import (
    CommodityCreate,
    CommodityResponse,
    CommodityUpdate,
    MarketCreate,
    MarketResponse,
    MarketUpdate,
)


# -----------------------------------------------------------------------------
# Master Data Komoditas (FR-50, FR-52)
# -----------------------------------------------------------------------------


def list_commodities(
    db: Session,
    current_user: User,
    include_inactive: bool = False,
) -> list[CommodityResponse]:
    """Mengambil daftar komoditas (hanya aktif bagi warga; admin bisa tampilkan nonaktif)."""
    stmt = select(Commodity)
    if not (include_inactive and current_user.role == "admin"):
        stmt = stmt.where(Commodity.is_active.is_(True))
    stmt = stmt.order_by(Commodity.id.asc())

    rows = db.scalars(stmt).all()
    return [CommodityResponse.model_validate(item) for item in rows]


def create_commodity(payload: CommodityCreate, db: Session) -> CommodityResponse:
    """Menambahkan komoditas baru (khusus admin)."""
    existing = db.scalar(
        select(Commodity).where(func.lower(Commodity.nama) == payload.nama.lower())
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Komoditas '{payload.nama}' sudah terdaftar.",
        )

    commodity = Commodity(
        nama=payload.nama,
        satuan_baku=payload.satuan_baku,
        is_active=True,
    )
    db.add(commodity)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Komoditas '{payload.nama}' sudah terdaftar.",
        ) from exc

    db.refresh(commodity)
    return CommodityResponse.model_validate(commodity)


def update_commodity(
    commodity_id: int,
    payload: CommodityUpdate,
    db: Session,
) -> CommodityResponse:
    """Memperbarui data komoditas berdasarkan ID (khusus admin)."""
    commodity = db.get(Commodity, commodity_id)
    if commodity is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Komoditas tidak ditemukan.",
        )

    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Tidak ada data perubahan yang dikirim.",
        )

    if "nama" in updates and updates["nama"] is not None:
        duplicate = db.scalar(
            select(Commodity).where(
                func.lower(Commodity.nama) == updates["nama"].lower(),
                Commodity.id != commodity_id,
            )
        )
        if duplicate is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Komoditas '{updates['nama']}' sudah terdaftar.",
            )

    for field_name, field_value in updates.items():
        setattr(commodity, field_name, field_value)

    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Nama komoditas sudah digunakan oleh data lain.",
        ) from exc

    db.refresh(commodity)
    return CommodityResponse.model_validate(commodity)


def soft_delete_commodity(commodity_id: int, db: Session) -> dict:
    """Menonaktifkan komoditas (soft delete: is_active = 0) sesuai FR-52."""
    commodity = db.get(Commodity, commodity_id)
    if commodity is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Komoditas tidak ditemukan.",
        )

    commodity.is_active = False
    db.commit()
    db.refresh(commodity)
    return {
        "message": f"Komoditas '{commodity.nama}' berhasil dinonaktifkan.",
        "data": CommodityResponse.model_validate(commodity),
    }


# -----------------------------------------------------------------------------
# Master Data Pasar & Lokasi (FR-51, FR-52)
# -----------------------------------------------------------------------------


def list_markets(
    db: Session,
    current_user: User,
    area: str | None = None,
    jenis_tempat: str | None = None,
    include_inactive: bool = False,
) -> list[MarketResponse]:
    """Mengambil daftar pasar/lokasi dengan filter opsional wilayah baku (?area=)."""
    stmt = select(Market)

    if not (include_inactive and current_user.role == "admin"):
        stmt = stmt.where(Market.is_active.is_(True))

    if area is not None and area.strip() != "":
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
        stmt = stmt.where(Market.wilayah == cleaned_area)

    if jenis_tempat is not None and jenis_tempat.strip() != "":
        cleaned_jenis = jenis_tempat.strip()
        if cleaned_jenis not in JENIS_TEMPAT_VALID:
            daftar_jenis = ", ".join(JENIS_TEMPAT_VALID)
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=(
                    f"Jenis tempat '{cleaned_jenis}' tidak valid. "
                    f"Pilihan valid: {daftar_jenis}."
                ),
            )
        stmt = stmt.where(Market.jenis_tempat == cleaned_jenis)

    stmt = stmt.order_by(
        Market.wilayah.asc(),
        Market.jenis_tempat.asc(),
        Market.nama.asc(),
    )
    rows = db.scalars(stmt).all()
    return [MarketResponse.model_validate(item) for item in rows]


def create_market(payload: MarketCreate, db: Session) -> MarketResponse:
    """Menambahkan pasar atau lokasi baru pada salah satu wilayah baku (khusus admin)."""
    existing = db.scalar(
        select(Market).where(
            func.lower(Market.nama) == payload.nama.lower(),
            Market.wilayah == payload.wilayah,
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Lokasi '{payload.nama}' di wilayah '{payload.wilayah}' sudah terdaftar.",
        )

    market = Market(
        nama=payload.nama,
        wilayah=payload.wilayah,
        jenis_tempat=payload.jenis_tempat,
        is_active=True,
    )
    db.add(market)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Lokasi '{payload.nama}' di wilayah '{payload.wilayah}' sudah terdaftar.",
        ) from exc

    db.refresh(market)
    return MarketResponse.model_validate(market)


def update_market(
    market_id: int,
    payload: MarketUpdate,
    db: Session,
) -> MarketResponse:
    """Memperbarui data pasar atau lokasi berdasarkan ID (khusus admin)."""
    market = db.get(Market, market_id)
    if market is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Pasar atau lokasi tidak ditemukan.",
        )

    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Tidak ada data perubahan yang dikirim.",
        )

    target_nama = updates.get("nama", market.nama)
    target_wilayah = updates.get("wilayah", market.wilayah)
    duplicate = db.scalar(
        select(Market).where(
            func.lower(Market.nama) == target_nama.lower(),
            Market.wilayah == target_wilayah,
            Market.id != market_id,
        )
    )
    if duplicate is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Lokasi '{target_nama}' di wilayah '{target_wilayah}' sudah terdaftar.",
        )

    for field_name, field_value in updates.items():
        setattr(market, field_name, field_value)

    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Nama pasar/lokasi pada wilayah tersebut sudah digunakan.",
        ) from exc

    db.refresh(market)
    return MarketResponse.model_validate(market)


def soft_delete_market(market_id: int, db: Session) -> dict:
    """Menonaktifkan pasar/lokasi (soft delete: is_active = 0) sesuai FR-52."""
    market = db.get(Market, market_id)
    if market is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Pasar atau lokasi tidak ditemukan.",
        )

    market.is_active = False
    db.commit()
    db.refresh(market)
    return {
        "message": f"Lokasi '{market.nama}' berhasil dinonaktifkan.",
        "data": MarketResponse.model_validate(market),
    }
