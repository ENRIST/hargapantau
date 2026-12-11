"""Model ORM untuk tabel `reference_prices` (Data PIHPS Bank Indonesia)."""

from datetime import date
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Date,
    Enum,
    ForeignKey,
    Integer,
    Numeric,
    UniqueConstraint,
)
from sqlalchemy.dialects.mysql import INTEGER as MYSQL_INTEGER
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.config import WILAYAH_BAKU
from app.core.database import Base


class ReferencePrice(Base):
    """Representasi harga acuan resmi PIHPS per komoditas, wilayah baku, dan hari kerja."""

    __tablename__ = "reference_prices"
    __table_args__ = (
        CheckConstraint("harga_pihps > 0", name="chk_ref_harga_pihps"),
        UniqueConstraint(
            "commodity_id",
            "wilayah",
            "tanggal",
            name="uq_ref_commodity_wilayah_tanggal",
        ),
    )

    id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        primary_key=True,
        autoincrement=True,
    )
    commodity_id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        ForeignKey("commodities.id", ondelete="RESTRICT", onupdate="CASCADE"),
        nullable=False,
    )
    wilayah: Mapped[str] = mapped_column(
        Enum(*WILAYAH_BAKU, name="ref_wilayah_baku_enum"),
        nullable=False,
    )
    tanggal: Mapped[date] = mapped_column(Date, nullable=False)
    harga_pihps: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)

    commodity = relationship("Commodity", foreign_keys=[commodity_id])
