"""Service deteksi anomali berbasis kuartil interpolasi linear R-7 (IQR) dan aturan cold-start."""

import math
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.market import Market
from app.models.price_report import PriceReport
from app.services.pihps_service import PihpsLookupResult, get_latest_pihps_price

MIN_IQR_COMPARATORS = 5
IQR_MULTIPLIER = 1.5
COLD_START_DEVIATION_PCT = 40.0


@dataclass(frozen=True)
class IqrBounds:
    """Ringkasan kuartil dan batas wajar IQR (metode R-7)."""

    q1: float
    median: float
    q3: float
    iqr: float
    lower_bound: float
    upper_bound: float


@dataclass(frozen=True)
class IqrEvaluationResult:
    """Hasil evaluasi kewajaran satu laporan harga."""

    status: str  # "valid" atau "flagged"
    flag_reason: str | None
    metode: str  # "iqr", "cold_start_pihps", "cold_start_tanpa_pihps"
    jumlah_pembanding: int
    bounds: IqrBounds | None = None
    pihps: PihpsLookupResult | None = None


def _format_rupiah(value: float) -> str:
    """Memformat angka rupiah gaya Indonesia (mis. 15.000)."""
    return f"Rp{value:,.0f}".replace(",", ".")


def calculate_percentile_r7(sorted_values: Sequence[float], p: float) -> float:
    """Menghitung persentil dengan metode interpolasi linear R-7.

    Rumus R-7 (setara `numpy.percentile(..., method='linear')` & `PERCENTILE.INC` Excel):
        h = (n - 1) * p
        Q(p) = x[floor(h)] + (h - floor(h)) * (x[ceil(h)] - x[floor(h)])
    """
    n = len(sorted_values)
    if n == 0:
        raise ValueError("Daftar nilai tidak boleh kosong untuk menghitung persentil.")
    if p < 0.0 or p > 1.0:
        raise ValueError("Nilai persentil p harus berada di rentang [0.0, 1.0].")
    if n == 1:
        return float(sorted_values[0])

    h = (n - 1) * p
    lower_idx = math.floor(h)
    upper_idx = math.ceil(h)
    fraction = h - lower_idx
    lower_val = float(sorted_values[lower_idx])
    upper_val = float(sorted_values[upper_idx])
    return lower_val + fraction * (upper_val - lower_val)


def calculate_median(values: Sequence[float | Decimal]) -> float:
    """Menghitung median (persentil ke-50 R-7) dalam lapisan service."""
    if not values:
        raise ValueError("Daftar nilai tidak boleh kosong untuk menghitung median.")
    sorted_vals = sorted(float(v) for v in values)
    return round(calculate_percentile_r7(sorted_vals, 0.5), 2)


def calculate_iqr_bounds(values: Sequence[float | Decimal]) -> IqrBounds:
    """Menghitung Q1, median, Q3, IQR, batas bawah, dan batas atas (metode R-7)."""
    if not values:
        raise ValueError("Daftar nilai tidak boleh kosong untuk menghitung IQR.")
    sorted_vals = sorted(float(v) for v in values)
    q1 = calculate_percentile_r7(sorted_vals, 0.25)
    median = calculate_percentile_r7(sorted_vals, 0.50)
    q3 = calculate_percentile_r7(sorted_vals, 0.75)
    iqr = q3 - q1
    lower_bound = q1 - (IQR_MULTIPLIER * iqr)
    upper_bound = q3 + (IQR_MULTIPLIER * iqr)
    return IqrBounds(
        q1=round(q1, 2),
        median=round(median, 2),
        q3=round(q3, 2),
        iqr=round(iqr, 2),
        lower_bound=round(lower_bound, 2),
        upper_bound=round(upper_bound, 2),
    )


def get_comparator_prices(
    db: Session,
    commodity_id: int,
    wilayah: str,
    reference_date: date,
    include_synthetic: bool = False,
    exclude_report_id: int | None = None,
) -> list[float]:
    """Mengambil harga pembanding 7 hari terakhir pada komoditas & wilayah yang sama.

    Secara baku hanya memakai laporan asli (`is_synthetic = 0`) berstatus `valid`/`approved`.
    """
    window_start = reference_date - timedelta(days=7)
    stmt = (
        select(PriceReport.harga)
        .join(Market, PriceReport.market_id == Market.id)
        .where(
            PriceReport.commodity_id == commodity_id,
            Market.wilayah == wilayah,
            PriceReport.status.in_(("valid", "approved")),
            PriceReport.tanggal_amati >= window_start,
            PriceReport.tanggal_amati <= reference_date,
        )
    )
    if not include_synthetic:
        stmt = stmt.where(PriceReport.is_synthetic.is_(False))
    if exclude_report_id is not None:
        stmt = stmt.where(PriceReport.id != exclude_report_id)

    stmt = stmt.order_by(PriceReport.harga.asc())
    return [float(val) for val in db.scalars(stmt).all()]


def evaluate_price_anomaly(
    harga: Decimal | float,
    comparator_prices: Sequence[float | Decimal],
    pihps_result: PihpsLookupResult | None,
    cold_start_threshold_pct: float = COLD_START_DEVIATION_PCT,
) -> IqrEvaluationResult:
    """Mengevaluasi kewajaran harga memakai IQR R-7 atau aturan cold-start 40% PIHPS."""
    harga_val = float(harga)
    jumlah_pembanding = len(comparator_prices)

    if jumlah_pembanding >= MIN_IQR_COMPARATORS:
        bounds = calculate_iqr_bounds(comparator_prices)
        if harga_val < bounds.lower_bound or harga_val > bounds.upper_bound:
            arah = "di bawah batas bawah" if harga_val < bounds.lower_bound else "di atas batas atas"
            reason = (
                f"Harga {_format_rupiah(harga_val)} berada {arah} wajar IQR "
                f"[{_format_rupiah(bounds.lower_bound)} - {_format_rupiah(bounds.upper_bound)}] "
                f"(Q1={_format_rupiah(bounds.q1)}, Q3={_format_rupiah(bounds.q3)}, "
                f"IQR={_format_rupiah(bounds.iqr)})."
            )
            return IqrEvaluationResult(
                status="flagged",
                flag_reason=reason,
                metode="iqr",
                jumlah_pembanding=jumlah_pembanding,
                bounds=bounds,
                pihps=pihps_result,
            )

        return IqrEvaluationResult(
            status="valid",
            flag_reason=None,
            metode="iqr",
            jumlah_pembanding=jumlah_pembanding,
            bounds=bounds,
            pihps=pihps_result,
        )

    # Aturan cold-start (FR-32): pembanding < 5
    if pihps_result is not None and float(pihps_result.harga_pihps) > 0:
        pihps_val = float(pihps_result.harga_pihps)
        deviation_pct = abs(harga_val - pihps_val) / pihps_val * 100.0
        if deviation_pct > cold_start_threshold_pct:
            reason = (
                f"Harga {_format_rupiah(harga_val)} menyimpang {deviation_pct:.1f}% "
                f"(> {cold_start_threshold_pct:.0f}%) dari harga referensi PIHPS "
                f"{_format_rupiah(pihps_val)} pada {pihps_result.tanggal_rujukan.isoformat()} "
                f"(aturan cold-start, data pembanding {jumlah_pembanding} < {MIN_IQR_COMPARATORS})."
            )
            return IqrEvaluationResult(
                status="flagged",
                flag_reason=reason,
                metode="cold_start_pihps",
                jumlah_pembanding=jumlah_pembanding,
                bounds=None,
                pihps=pihps_result,
            )

        return IqrEvaluationResult(
            status="valid",
            flag_reason=None,
            metode="cold_start_pihps",
            jumlah_pembanding=jumlah_pembanding,
            bounds=None,
            pihps=pihps_result,
        )

    # Tidak ada data PIHPS & pembanding < 5 -> tetap valid
    return IqrEvaluationResult(
        status="valid",
        flag_reason=None,
        metode="cold_start_tanpa_pihps",
        jumlah_pembanding=jumlah_pembanding,
        bounds=None,
        pihps=None,
    )


def evaluate_report_for_db(
    db: Session,
    commodity_id: int,
    wilayah: str,
    harga: Decimal | float,
    tanggal_amati: date,
    include_synthetic: bool = False,
    exclude_report_id: int | None = None,
) -> IqrEvaluationResult:
    """Mengambil pembanding & PIHPS dari database lalu menjalankan evaluasi IQR/cold-start."""
    comparators = get_comparator_prices(
        db=db,
        commodity_id=commodity_id,
        wilayah=wilayah,
        reference_date=tanggal_amati,
        include_synthetic=include_synthetic,
        exclude_report_id=exclude_report_id,
    )
    pihps_result = get_latest_pihps_price(
        db=db,
        commodity_id=commodity_id,
        wilayah=wilayah,
        target_date=tanggal_amati,
    )
    return evaluate_price_anomaly(
        harga=harga,
        comparator_prices=comparators,
        pihps_result=pihps_result,
    )
