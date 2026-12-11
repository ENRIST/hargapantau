"""Router pelaporan harga & moderasi admin: /api/v1/reports/* (FR-10 s.d. FR-14, FR-30 s.d. FR-34)."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.controllers import report_controller
from app.core.database import get_db
from app.core.security import require_admin, require_warga
from app.models.user import User
from app.schemas.report import (
    FlaggedReportResponse,
    ReportCreateRequest,
    ReportModerateRequest,
    ReportResponse,
    SyntheticReportCreateRequest,
)

router = APIRouter(prefix="/reports", tags=["Laporan Harga & Moderasi"])


@router.post(
    "",
    response_model=ReportResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Kirim laporan harga baru (Warga, maks. 3/komoditas/hari)",
)
def submit_report(
    payload: ReportCreateRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_warga),
) -> ReportResponse:
    return report_controller.create_report(
        payload=payload,
        db=db,
        current_user=current_user,
    )


@router.post(
    "/synthetic",
    response_model=ReportResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Kirim laporan sintetis untuk simulasi evaluasi IQR (Admin)",
)
def submit_synthetic_report(
    payload: SyntheticReportCreateRequest,
    db: Session = Depends(get_db),
    admin_user: User = Depends(require_admin),
) -> ReportResponse:
    return report_controller.create_synthetic_report(
        payload=payload,
        db=db,
        admin_user=admin_user,
    )


@router.get(
    "/mine",
    response_model=list[ReportResponse],
    status_code=status.HTTP_200_OK,
    summary="Lihat riwayat laporan harga sendiri (Warga)",
)
def get_my_reports(
    db: Session = Depends(get_db),
    current_user: User = Depends(require_warga),
) -> list[ReportResponse]:
    return report_controller.list_my_reports(db=db, current_user=current_user)


@router.get(
    "/flagged",
    response_model=list[FlaggedReportResponse],
    status_code=status.HTTP_200_OK,
    summary="Lihat antrean moderasi laporan flagged beserta sebaran pembanding (Admin)",
)
def get_flagged_reports(
    include_synthetic: bool = Query(
        default=False,
        description="Sertakan laporan sintetis yang berstatus flagged.",
    ),
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
) -> list[FlaggedReportResponse]:
    return report_controller.list_flagged_reports(
        db=db,
        include_synthetic=include_synthetic,
    )


@router.patch(
    "/{report_id}",
    response_model=ReportResponse,
    status_code=status.HTTP_200_OK,
    summary="Setujui (approved) atau tolak (rejected) laporan flagged (Admin)",
)
def moderate_flagged_report(
    report_id: int,
    payload: ReportModerateRequest,
    db: Session = Depends(get_db),
    admin_user: User = Depends(require_admin),
) -> ReportResponse:
    return report_controller.moderate_report(
        report_id=report_id,
        payload=payload,
        db=db,
        admin_user=admin_user,
    )
