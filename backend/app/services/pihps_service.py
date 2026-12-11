"""Service referensi harga resmi PIHPS dan perbandingan terhadap pasar tradisional."""

from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.commodity import Commodity
from app.models.market import Market
from app.models.price_report import PriceReport
from app.models.reference_price import ReferencePrice
from app.schemas.price import PihpsComparisonResponse


@dataclass(frozen=True)
class PihpsLookupResult:
    """Hasil pencarian harga PIHPS beserta status fallback hari kerja terakhir."""

    harga_pihps: Decimal
    tanggal_rujukan: date
    is_fallback: bool


def get_latest_pihps_price(
    db: Session,
    commodity_id: int,
    wilayah: str,
    target_date: date,
) -> PihpsLookupResult | None:
    """Mencari harga PIHPS tepat pada `target_date` atau fallback ke hari kerja terakhir (FR-43)."""
    stmt = (
        select(ReferencePrice)
        .where(
            ReferencePrice.commodity_id == commodity_id,
            ReferencePrice.wilayah == wilayah,
            ReferencePrice.tanggal <= target_date,
        )
        .order_by(ReferencePrice.tanggal.desc())
        .limit(1)
    )
    row = db.scalar(stmt)
    if row is None:
        return None
    return PihpsLookupResult(
        harga_pihps=row.harga_pihps,
        tanggal_rujukan=row.tanggal,
        is_fallback=(row.tanggal < target_date),
    )


def calculate_pihps_difference(
    median_aplikasi: float | Decimal,
    harga_pihps: float | Decimal,
) -> tuple[float, float]:
    """Menghitung selisih nominal dan selisih persen absolut terhadap harga PIHPS.

    Rumus PRD Bagian 9:
        Selisih (%) = |Median Aplikasi - Harga PIHPS| / Harga PIHPS * 100%
    """
    app_val = float(median_aplikasi)
    pihps_val = float(harga_pihps)
    if pihps_val <= 0:
        raise ValueError("Harga PIHPS harus lebih besar dari 0.")

    selisih_nominal = round(app_val - pihps_val, 2)
    selisih_persen = round((abs(app_val - pihps_val) / pihps_val) * 100.0, 2)
    return selisih_nominal, selisih_persen


def compare_with_pihps(
    db: Session,
    commodity: Commodity,
    wilayah: str,
    target_date: date,
) -> PihpsComparisonResponse:
    """Membandingkan median laporan pasar tradisional (7 hari) dengan data PIHPS (FR-41 s.d. FR-43)."""
    from app.services.iqr_service import calculate_median

    window_start = target_date - timedelta(days=7)
    stmt = (
        select(PriceReport.harga)
        .join(Market, PriceReport.market_id == Market.id)
        .where(
            PriceReport.commodity_id == commodity.id,
            Market.wilayah == wilayah,
            Market.jenis_tempat == "pasar_tradisional",
            PriceReport.status.in_(("valid", "approved")),
            PriceReport.is_synthetic.is_(False),
            PriceReport.tanggal_amati >= window_start,
            PriceReport.tanggal_amati <= target_date,
        )
        .order_by(PriceReport.harga.asc())
    )
    prices = [float(val) for val in db.scalars(stmt).all()]
    jumlah_laporan = len(prices)
    median_aplikasi = calculate_median(prices) if prices else None

    pihps_lookup = get_latest_pihps_price(
        db=db,
        commodity_id=commodity.id,
        wilayah=wilayah,
        target_date=target_date,
    )

    harga_pihps: float | None = None
    tanggal_rujukan: date | None = None
    is_fallback = False
    selisih_nominal: float | None = None
    selisih_persen: float | None = None
    catatan_parts: list[str] = []

    if pihps_lookup is not None:
        harga_pihps = round(float(pihps_lookup.harga_pihps), 2)
        tanggal_rujukan = pihps_lookup.tanggal_rujukan
        is_fallback = pihps_lookup.is_fallback
        if is_fallback:
            catatan_parts.append(
                f"Data PIHPS tidak tersedia pada {target_date.isoformat()}, "
                f"menggunakan data hari kerja terakhir ({tanggal_rujukan.isoformat()})."
            )
    else:
        catatan_parts.append("Data referensi PIHPS belum tersedia untuk komoditas dan wilayah ini.")

    if median_aplikasi is None:
        catatan_parts.append(
            "Belum ada laporan valid dari pasar tradisional dalam 7 hari terakhir."
        )
    elif harga_pihps is not None:
        selisih_nominal, selisih_persen = calculate_pihps_difference(
            median_aplikasi=median_aplikasi,
            harga_pihps=harga_pihps,
        )

    return PihpsComparisonResponse(
        commodity_id=commodity.id,
        commodity_nama=commodity.nama,
        satuan_baku=commodity.satuan_baku,
        wilayah=wilayah,
        tanggal_diminta=target_date,
        median_aplikasi=median_aplikasi,
        jumlah_laporan_pasar_tradisional=jumlah_laporan,
        harga_pihps=harga_pihps,
        tanggal_rujukan_pihps=tanggal_rujukan,
        is_fallback=is_fallback,
        selisih_nominal=selisih_nominal,
        selisih_persen=selisih_persen,
        catatan=" ".join(catatan_parts) if catatan_parts else None,
    )
