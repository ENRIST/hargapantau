"""Model ORM untuk tabel `markets`."""

from sqlalchemy import Boolean, Enum, Integer, String, UniqueConstraint
from sqlalchemy.dialects.mysql import INTEGER as MYSQL_INTEGER
from sqlalchemy.orm import Mapped, mapped_column

from app.core.config import JENIS_TEMPAT_VALID, WILAYAH_BAKU
from app.core.database import Base


class Market(Base):
    """Representasi master data pasar tradisional, warung generik, atau swalayan."""

    __tablename__ = "markets"
    __table_args__ = (
        UniqueConstraint("nama", "wilayah", name="uq_markets_nama_wilayah"),
    )

    id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        primary_key=True,
        autoincrement=True,
    )
    nama: Mapped[str] = mapped_column(String(150), nullable=False)
    wilayah: Mapped[str] = mapped_column(
        Enum(*WILAYAH_BAKU, name="wilayah_baku_enum"),
        nullable=False,
    )
    jenis_tempat: Mapped[str] = mapped_column(
        Enum(*JENIS_TEMPAT_VALID, name="jenis_tempat_enum"),
        nullable=False,
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True,
    )
