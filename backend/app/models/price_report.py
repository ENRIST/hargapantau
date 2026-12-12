"""Model ORM untuk tabel `price_reports`."""

from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    Enum,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    TIMESTAMP,
    func,
)
from sqlalchemy.dialects.mysql import BIGINT as MYSQL_BIGINT
from sqlalchemy.dialects.mysql import INTEGER as MYSQL_INTEGER
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class PriceReport(Base):
    """Representasi laporan harga komoditas oleh warga maupun data sintetis."""

    __tablename__ = "price_reports"
    __table_args__ = (
        CheckConstraint("harga_input > 0", name="chk_reports_harga_input"),
        CheckConstraint("harga > 0", name="chk_reports_harga"),
        Index("idx_reports_lookup", "commodity_id", "market_id", "tanggal_amati", "status"),
        Index("idx_reports_status", "status"),
        Index("idx_reports_user_day", "user_id", "commodity_id", "created_at"),
        Index("idx_reports_synthetic", "is_synthetic", "is_anomaly_ground_truth"),
    )

    id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_BIGINT(unsigned=True), "mysql"),
        primary_key=True,
        autoincrement=True,
    )
    user_id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        ForeignKey("users.id", ondelete="RESTRICT", onupdate="CASCADE"),
        nullable=False,
    )
    commodity_id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        ForeignKey("commodities.id", ondelete="RESTRICT", onupdate="CASCADE"),
        nullable=False,
    )
    market_id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        ForeignKey("markets.id", ondelete="RESTRICT", onupdate="CASCADE"),
        nullable=False,
    )
    harga_input: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    satuan_input: Mapped[str] = mapped_column(String(20), nullable=False)
    harga: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    tanggal_amati: Mapped[date] = mapped_column(Date, nullable=False)
    status: Mapped[str] = mapped_column(
        Enum("valid", "flagged", "approved", "rejected", name="report_status_enum"),
        nullable=False,
        default="valid",
    )
    flag_reason: Mapped[str | None] = mapped_column(String(255), nullable=True, default=None)
    is_synthetic: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_anomaly_ground_truth: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    reviewed_by: Mapped[int | None] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        ForeignKey("users.id", ondelete="SET NULL", onupdate="CASCADE"),
        nullable=True,
        default=None,
    )
    created_at: Mapped[datetime] = mapped_column(
        TIMESTAMP,
        nullable=False,
        default=datetime.now,
        server_default=func.current_timestamp(),
    )

    user = relationship("User", foreign_keys=[user_id])
    reviewer = relationship("User", foreign_keys=[reviewed_by])
    commodity = relationship("Commodity", foreign_keys=[commodity_id])
    market = relationship("Market", foreign_keys=[market_id])
