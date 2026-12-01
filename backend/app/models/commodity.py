"""Model ORM untuk tabel `commodities`."""

from sqlalchemy import Boolean, Enum, Integer, String
from sqlalchemy.dialects.mysql import INTEGER as MYSQL_INTEGER
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class Commodity(Base):
    """Representasi master data komoditas bahan pokok."""

    __tablename__ = "commodities"

    id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        primary_key=True,
        autoincrement=True,
    )
    nama: Mapped[str] = mapped_column(String(100), nullable=False, unique=True)
    satuan_baku: Mapped[str] = mapped_column(
        Enum("kg", "liter", name="satuan_baku_enum"),
        nullable=False,
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True,
    )
