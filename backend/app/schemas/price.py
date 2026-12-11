"""Skema Pydantic untuk ringkasan harga acuan, tren harian, dan perbandingan PIHPS."""

from datetime import date, datetime

from pydantic import BaseModel


class PriceSummaryResponse(BaseModel):
    """Respons harga acuan (median, min, max, jumlah laporan 7 hari) - FR-20 s.d. FR-23."""

    commodity_id: int
    commodity_nama: str
    satuan_baku: str
    wilayah: str
    periode_hari: int = 7
    median: float | None = None
    min_harga: float | None = None
    max_harga: float | None = None
    jumlah_laporan: int
    data_belum_cukup: bool
    peringatan: str | None = None
    terakhir_diperbarui: datetime | None = None


class TrendPointResponse(BaseModel):
    """Satu titik harian untuk grafik tren harga (FR-22)."""

    tanggal: date
    median: float | None = None
    min_harga: float | None = None
    max_harga: float | None = None
    jumlah_laporan: int


class PriceTrendResponse(BaseModel):
    """Respons seri tren harga harian periode 7 atau 14 hari."""

    commodity_id: int
    commodity_nama: str
    satuan_baku: str
    wilayah: str
    days: int
    data: list[TrendPointResponse]


class PihpsComparisonResponse(BaseModel):
    """Respons perbandingan median aplikasi (pasar tradisional) vs PIHPS (FR-41 s.d. FR-43)."""

    commodity_id: int
    commodity_nama: str
    satuan_baku: str
    wilayah: str
    tanggal_diminta: date
    median_aplikasi: float | None = None
    jumlah_laporan_pasar_tradisional: int
    harga_pihps: float | None = None
    tanggal_rujukan_pihps: date | None = None
    is_fallback: bool = False
    selisih_nominal: float | None = None
    selisih_persen: float | None = None
    catatan: str | None = None
