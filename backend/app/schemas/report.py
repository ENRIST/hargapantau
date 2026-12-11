"""Skema Pydantic untuk modul pelaporan harga dan moderasi admin."""

from datetime import date, datetime
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, Field, field_validator


class ReportCreateRequest(BaseModel):
    """Payload laporan harga baru oleh warga (FR-10 s.d. FR-12)."""

    commodity_id: int = Field(..., gt=0)
    market_id: int = Field(..., gt=0)
    harga_input: Decimal = Field(..., gt=0)
    satuan_input: str = Field(..., min_length=1, max_length=20)
    tanggal_amati: date

    @field_validator("satuan_input")
    @classmethod
    def clean_satuan_input(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Satuan beli wajib diisi.")
        return cleaned


class SyntheticReportCreateRequest(ReportCreateRequest):
    """Payload laporan sintetis oleh admin untuk simulasi evaluasi IQR & MAPE."""

    is_synthetic: bool = True
    is_anomaly_ground_truth: bool = False
    user_id: int | None = Field(default=None, gt=0)
    use_synthetic_baseline: bool = False


class ReportModerateRequest(BaseModel):
    """Payload moderasi laporan flagged oleh admin (FR-34)."""

    status: Literal["approved", "rejected"]


class DistributionSummaryResponse(BaseModel):
    """Ringkasan sebaran harga pembanding untuk membantu moderasi admin."""

    metode: Literal["iqr", "cold_start_pihps", "cold_start_tanpa_pihps"]
    jumlah_pembanding: int
    q1: float | None = None
    median: float | None = None
    q3: float | None = None
    iqr: float | None = None
    batas_bawah: float | None = None
    batas_atas: float | None = None
    harga_pihps: float | None = None
    tanggal_rujukan_pihps: date | None = None


class ReportResponse(BaseModel):
    """Respons detail satu laporan harga."""

    id: int
    user_id: int
    commodity_id: int
    commodity_nama: str
    satuan_baku: str
    market_id: int
    market_nama: str
    wilayah: str
    jenis_tempat: str
    harga_input: float
    satuan_input: str
    harga: float
    tanggal_amati: date
    status: Literal["valid", "flagged", "approved", "rejected"]
    flag_reason: str | None = None
    is_synthetic: bool
    is_anomaly_ground_truth: bool
    reviewed_by: int | None = None
    created_at: datetime


class FlaggedReportResponse(ReportResponse):
    """Respons item antrean moderasi admin beserta ringkasan sebaran pembanding."""

    pelapor_nama: str
    sebaran_pembanding: DistributionSummaryResponse
