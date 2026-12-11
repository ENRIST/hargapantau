"""Controller pelaporan harga warga, input sintetis admin, dan moderasi antrean flagged."""

from datetime import date, datetime, time

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.commodity import Commodity
from app.models.market import Market
from app.models.price_report import PriceReport
from app.models.user import User
from app.schemas.report import (
    DistributionSummaryResponse,
    FlaggedReportResponse,
    ReportCreateRequest,
    ReportModerateRequest,
    ReportResponse,
    SyntheticReportCreateRequest,
)
from app.services.iqr_service import IqrEvaluationResult, evaluate_report_for_db
from app.services.unit_converter import convert_to_standard_price

MAX_DAILY_REPORTS_PER_COMMODITY = 3


def _build_report_response(report: PriceReport) -> ReportResponse:
    return ReportResponse(
        id=report.id,
        user_id=report.user_id,
        commodity_id=report.commodity_id,
        commodity_nama=report.commodity.nama,
        satuan_baku=report.commodity.satuan_baku,
        market_id=report.market_id,
        market_nama=report.market.nama,
        wilayah=report.market.wilayah,
        jenis_tempat=report.market.jenis_tempat,
        harga_input=float(report.harga_input),
        satuan_input=report.satuan_input,
        harga=float(report.harga),
        tanggal_amati=report.tanggal_amati,
        status=report.status,
        flag_reason=report.flag_reason,
        is_synthetic=bool(report.is_synthetic),
        is_anomaly_ground_truth=bool(report.is_anomaly_ground_truth),
        reviewed_by=report.reviewed_by,
        created_at=report.created_at,
    )


def _build_distribution_summary(eval_res: IqrEvaluationResult) -> DistributionSummaryResponse:
    return DistributionSummaryResponse(
        metode=eval_res.metode,
        jumlah_pembanding=eval_res.jumlah_pembanding,
        q1=eval_res.bounds.q1 if eval_res.bounds else None,
        median=eval_res.bounds.median if eval_res.bounds else None,
        q3=eval_res.bounds.q3 if eval_res.bounds else None,
        iqr=eval_res.bounds.iqr if eval_res.bounds else None,
        batas_bawah=eval_res.bounds.lower_bound if eval_res.bounds else None,
        batas_atas=eval_res.bounds.upper_bound if eval_res.bounds else None,
        harga_pihps=float(eval_res.pihps.harga_pihps) if eval_res.pihps else None,
        tanggal_rujukan_pihps=eval_res.pihps.tanggal_rujukan if eval_res.pihps else None,
    )


def _get_active_commodity_and_market(
    db: Session,
    commodity_id: int,
    market_id: int,
) -> tuple[Commodity, Market]:
    commodity = db.get(Commodity, commodity_id)
    if commodity is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Komoditas yang dipilih tidak ditemukan.",
        )
    if not commodity.is_active:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=f"Komoditas '{commodity.nama}' sedang tidak aktif dan tidak dapat dilaporkan.",
        )

    market = db.get(Market, market_id)
    if market is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Pasar atau lokasi yang dipilih tidak ditemukan.",
        )
    if not market.is_active:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=f"Lokasi '{market.nama}' sedang tidak aktif dan tidak dapat dilaporkan.",
        )

    return commodity, market


def _check_daily_report_limit(
    db: Session,
    user_id: int,
    commodity_id: int,
    today: date | None = None,
) -> None:
    """Membatasi maksimal 3 laporan per pengguna per komoditas per hari (FR-14)."""
    ref_today = today or date.today()
    day_start = datetime.combine(ref_today, time.min)
    day_end = datetime.combine(ref_today, time.max)

    count = db.scalar(
        select(func.count(PriceReport.id)).where(
            PriceReport.user_id == user_id,
            PriceReport.commodity_id == commodity_id,
            PriceReport.is_synthetic.is_(False),
            PriceReport.created_at >= day_start,
            PriceReport.created_at <= day_end,
        )
    )
    if (count or 0) >= MAX_DAILY_REPORTS_PER_COMMODITY:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=(
                f"Batas maksimal {MAX_DAILY_REPORTS_PER_COMMODITY} laporan per komoditas "
                "per hari telah tercapai. Silakan lapor kembali besok."
            ),
        )


def create_report(
    payload: ReportCreateRequest,
    db: Session,
    current_user: User,
) -> ReportResponse:
    """Menyimpan laporan harga warga dengan konversi satuan, limit harian, dan evaluasi IQR."""
    commodity, market = _get_active_commodity_and_market(
        db=db,
        commodity_id=payload.commodity_id,
        market_id=payload.market_id,
    )

    _check_daily_report_limit(
        db=db,
        user_id=current_user.id,
        commodity_id=commodity.id,
    )

    harga_baku = convert_to_standard_price(
        harga_input=payload.harga_input,
        satuan_input=payload.satuan_input,
        satuan_baku=commodity.satuan_baku,
        tanggal_amati=payload.tanggal_amati,
    )

    eval_result = evaluate_report_for_db(
        db=db,
        commodity_id=commodity.id,
        wilayah=market.wilayah,
        harga=harga_baku,
        tanggal_amati=payload.tanggal_amati,
        include_synthetic=False,
    )

    report = PriceReport(
        user_id=current_user.id,
        commodity_id=commodity.id,
        market_id=market.id,
        harga_input=payload.harga_input,
        satuan_input=payload.satuan_input,
        harga=harga_baku,
        tanggal_amati=payload.tanggal_amati,
        status=eval_result.status,
        flag_reason=eval_result.flag_reason,
        is_synthetic=False,
        is_anomaly_ground_truth=False,
    )
    db.add(report)
    db.commit()
    db.refresh(report)

    # Muat relasi untuk serialisasi respons
    report.commodity = commodity
    report.market = market
    return _build_report_response(report)


def create_synthetic_report(
    payload: SyntheticReportCreateRequest,
    db: Session,
    admin_user: User,
) -> ReportResponse:
    """Menyimpan laporan sintetis (khusus admin) tanpa batas 3/hari dan tetap dievaluasi IQR."""
    commodity, market = _get_active_commodity_and_market(
        db=db,
        commodity_id=payload.commodity_id,
        market_id=payload.market_id,
    )

    target_user_id = admin_user.id
    if payload.user_id is not None:
        target_user = db.get(User, payload.user_id)
        if target_user is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Pengguna pelapor yang ditentukan tidak ditemukan.",
            )
        target_user_id = target_user.id

    harga_baku = convert_to_standard_price(
        harga_input=payload.harga_input,
        satuan_input=payload.satuan_input,
        satuan_baku=commodity.satuan_baku,
        tanggal_amati=payload.tanggal_amati,
    )

    eval_result = evaluate_report_for_db(
        db=db,
        commodity_id=commodity.id,
        wilayah=market.wilayah,
        harga=harga_baku,
        tanggal_amati=payload.tanggal_amati,
        include_synthetic=payload.use_synthetic_baseline,
    )

    report = PriceReport(
        user_id=target_user_id,
        commodity_id=commodity.id,
        market_id=market.id,
        harga_input=payload.harga_input,
        satuan_input=payload.satuan_input,
        harga=harga_baku,
        tanggal_amati=payload.tanggal_amati,
        status=eval_result.status,
        flag_reason=eval_result.flag_reason,
        is_synthetic=payload.is_synthetic,
        is_anomaly_ground_truth=payload.is_anomaly_ground_truth,
    )
    db.add(report)
    db.commit()
    db.refresh(report)

    report.commodity = commodity
    report.market = market
    return _build_report_response(report)


def list_my_reports(
    db: Session,
    current_user: User,
) -> list[ReportResponse]:
    """Mengambil riwayat laporan harga milik pengguna aktif (FR-13)."""
    stmt = (
        select(PriceReport)
        .options(
            joinedload(PriceReport.commodity),
            joinedload(PriceReport.market),
        )
        .where(
            PriceReport.user_id == current_user.id,
            PriceReport.is_synthetic.is_(False),
        )
        .order_by(PriceReport.created_at.desc(), PriceReport.id.desc())
    )
    rows = db.scalars(stmt).all()
    return [_build_report_response(item) for item in rows]


def list_flagged_reports(
    db: Session,
    include_synthetic: bool = False,
) -> list[FlaggedReportResponse]:
    """Mengambil antrean moderasi laporan berstatus flagged beserta sebaran pembanding (FR-34)."""
    stmt = (
        select(PriceReport)
        .options(
            joinedload(PriceReport.user),
            joinedload(PriceReport.commodity),
            joinedload(PriceReport.market),
        )
        .where(PriceReport.status == "flagged")
    )
    if not include_synthetic:
        stmt = stmt.where(PriceReport.is_synthetic.is_(False))

    stmt = stmt.order_by(PriceReport.created_at.desc(), PriceReport.id.desc())
    rows = db.scalars(stmt).all()

    results: list[FlaggedReportResponse] = []
    for report in rows:
        eval_summary = evaluate_report_for_db(
            db=db,
            commodity_id=report.commodity_id,
            wilayah=report.market.wilayah,
            harga=report.harga,
            tanggal_amati=report.tanggal_amati,
            include_synthetic=False,
            exclude_report_id=report.id,
        )
        base_data = _build_report_response(report).model_dump()
        results.append(
            FlaggedReportResponse(
                **base_data,
                pelapor_nama=report.user.nama,
                sebaran_pembanding=_build_distribution_summary(eval_summary),
            )
        )
    return results


def moderate_report(
    report_id: int,
    payload: ReportModerateRequest,
    db: Session,
    admin_user: User,
) -> ReportResponse:
    """Menyetujui (approved) atau menolak (rejected) laporan flagged oleh admin (FR-34)."""
    stmt = (
        select(PriceReport)
        .options(
            joinedload(PriceReport.commodity),
            joinedload(PriceReport.market),
        )
        .where(PriceReport.id == report_id)
    )
    report = db.scalar(stmt)
    if report is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Laporan harga tidak ditemukan.",
        )

    if report.status != "flagged":
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=(
                f"Laporan berstatus '{report.status}' tidak dapat dimoderasi. "
                "Hanya laporan berstatus 'flagged' yang dapat disetujui atau ditolak."
            ),
        )

    report.status = payload.status
    report.reviewed_by = admin_user.id
    db.commit()
    db.refresh(report)
    return _build_report_response(report)
