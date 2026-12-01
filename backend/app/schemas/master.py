"""Skema Pydantic untuk master data komoditas dan pasar/lokasi."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, computed_field, field_validator

from app.core.config import OPSI_SATUAN_PER_BAKU

WilayahLiteral = Literal[
    "Surabaya Pusat",
    "Surabaya Timur",
    "Surabaya Barat",
    "Surabaya Utara",
    "Surabaya Selatan",
    "Sidoarjo",
]

JenisTempatLiteral = Literal[
    "pasar_tradisional",
    "warung",
    "swalayan",
]

SatuanBakuLiteral = Literal["kg", "liter"]


class CommodityCreate(BaseModel):
    """Payload penambahan komoditas baru (admin)."""

    nama: str = Field(..., min_length=2, max_length=100)
    satuan_baku: SatuanBakuLiteral

    @field_validator("nama")
    @classmethod
    def clean_nama(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nama komoditas wajib diisi minimal 2 karakter.")
        return cleaned


class CommodityUpdate(BaseModel):
    """Payload pembaruan komoditas (admin)."""

    nama: str | None = Field(default=None, min_length=2, max_length=100)
    satuan_baku: SatuanBakuLiteral | None = None
    is_active: bool | None = None

    @field_validator("nama")
    @classmethod
    def clean_nama(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nama komoditas wajib diisi minimal 2 karakter.")
        return cleaned


class CommodityResponse(BaseModel):
    """Respons data komoditas beserta daftar opsi satuan beli praktis (FR-11)."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    satuan_baku: SatuanBakuLiteral
    is_active: bool

    @computed_field
    @property
    def opsi_satuan(self) -> list[str]:
        return OPSI_SATUAN_PER_BAKU.get(self.satuan_baku, [])


class MarketCreate(BaseModel):
    """Payload penambahan pasar atau lokasi baru (admin)."""

    nama: str = Field(..., min_length=2, max_length=150)
    wilayah: WilayahLiteral
    jenis_tempat: JenisTempatLiteral

    @field_validator("nama")
    @classmethod
    def clean_nama(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nama pasar atau lokasi wajib diisi minimal 2 karakter.")
        return cleaned


class MarketUpdate(BaseModel):
    """Payload pembaruan pasar atau lokasi (admin)."""

    nama: str | None = Field(default=None, min_length=2, max_length=150)
    wilayah: WilayahLiteral | None = None
    jenis_tempat: JenisTempatLiteral | None = None
    is_active: bool | None = None

    @field_validator("nama")
    @classmethod
    def clean_nama(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nama pasar atau lokasi wajib diisi minimal 2 karakter.")
        return cleaned


class MarketResponse(BaseModel):
    """Respons data master pasar/warung/swalayan."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    wilayah: WilayahLiteral
    jenis_tempat: JenisTempatLiteral
    is_active: bool
