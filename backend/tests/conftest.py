"""Fixture bersama untuk pengujian unit backend HargaPantau (SQLite in-memory)."""

from collections.abc import Generator

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.database import Base
from app.core.security import hash_password
from app.models import Commodity, Market, User


@pytest.fixture()
def db_session() -> Generator[Session, None, None]:
    """Menyediakan sesi database SQLite in-memory terisolasi per fungsi uji."""
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    Base.metadata.create_all(bind=engine)

    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()
        Base.metadata.drop_all(bind=engine)


@pytest.fixture()
def seeded_master(db_session: Session) -> dict:
    """Mengisi data master minimal (admin, warga, komoditas, pasar tradisional, warung, swalayan)."""
    admin = User(
        nama="Admin Uji",
        email="admin.uji@hargapantau.id",
        password_hash=hash_password("admin123"),
        role="admin",
    )
    warga = User(
        nama="Warga Uji",
        email="warga.uji@hargapantau.id",
        password_hash=hash_password("warga123"),
        role="warga",
    )
    beras = Commodity(nama="Beras", satuan_baku="kg", is_active=True)
    minyak = Commodity(nama="Minyak Goreng", satuan_baku="liter", is_active=True)

    pasar_pusat = Market(
        nama="Pasar Genteng Baru",
        wilayah="Surabaya Pusat",
        jenis_tempat="pasar_tradisional",
        is_active=True,
    )
    warung_pusat = Market(
        nama="Warung Sekitar Surabaya Pusat",
        wilayah="Surabaya Pusat",
        jenis_tempat="warung",
        is_active=True,
    )
    swalayan_pusat = Market(
        nama="Swalayan Surabaya Pusat",
        wilayah="Surabaya Pusat",
        jenis_tempat="swalayan",
        is_active=True,
    )
    pasar_sidoarjo = Market(
        nama="Pasar Larangan",
        wilayah="Sidoarjo",
        jenis_tempat="pasar_tradisional",
        is_active=True,
    )

    db_session.add_all(
        [
            admin,
            warga,
            beras,
            minyak,
            pasar_pusat,
            warung_pusat,
            swalayan_pusat,
            pasar_sidoarjo,
        ]
    )
    db_session.commit()
    for obj in (
        admin,
        warga,
        beras,
        minyak,
        pasar_pusat,
        warung_pusat,
        swalayan_pusat,
        pasar_sidoarjo,
    ):
        db_session.refresh(obj)

    return {
        "admin": admin,
        "warga": warga,
        "beras": beras,
        "minyak": minyak,
        "pasar_pusat": pasar_pusat,
        "warung_pusat": warung_pusat,
        "swalayan_pusat": swalayan_pusat,
        "pasar_sidoarjo": pasar_sidoarjo,
    }
