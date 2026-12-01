"""Model ORM untuk tabel `users`."""

from datetime import datetime

from sqlalchemy import Enum, Integer, String, TIMESTAMP, func
from sqlalchemy.dialects.mysql import INTEGER as MYSQL_INTEGER
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class User(Base):
    """Representasi akun pengguna (warga atau admin)."""

    __tablename__ = "users"

    id: Mapped[int] = mapped_column(
        Integer().with_variant(MYSQL_INTEGER(unsigned=True), "mysql"),
        primary_key=True,
        autoincrement=True,
    )
    nama: Mapped[str] = mapped_column(String(100), nullable=False)
    email: Mapped[str] = mapped_column(String(150), nullable=False, unique=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    role: Mapped[str] = mapped_column(
        Enum("warga", "admin", name="user_role_enum"),
        nullable=False,
        default="warga",
    )
    created_at: Mapped[datetime] = mapped_column(
        TIMESTAMP,
        nullable=False,
        server_default=func.current_timestamp(),
    )
