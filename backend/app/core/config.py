"""Konfigurasi aplikasi dan konstanta domain HargaPantau."""

from functools import lru_cache
from pathlib import Path
from urllib.parse import quote_plus

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_ROOT = Path(__file__).resolve().parents[2]
ENV_FILE_PATH = BACKEND_ROOT / ".env"

WILAYAH_BAKU: tuple[str, ...] = (
    "Surabaya Pusat",
    "Surabaya Timur",
    "Surabaya Barat",
    "Surabaya Utara",
    "Surabaya Selatan",
    "Sidoarjo",
)

JENIS_TEMPAT_VALID: tuple[str, ...] = (
    "pasar_tradisional",
    "warung",
    "swalayan",
)

SATUAN_BAKU_VALID: tuple[str, ...] = (
    "kg",
    "liter",
)

OPSI_SATUAN_PER_BAKU: dict[str, list[str]] = {
    "kg": ["100g", "250g", "500g", "1kg"],
    "liter": ["250ml", "500ml", "1L", "2L"],
}


class Settings(BaseSettings):
    """Pengaturan aplikasi yang dibaca dari file backend/.env."""

    model_config = SettingsConfigDict(
        env_file=str(ENV_FILE_PATH),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    APP_HOST: str = "127.0.0.1"
    APP_PORT: int = 8000

    DB_HOST: str = "127.0.0.1"
    DB_PORT: int = 3306
    DB_NAME: str = "hargapantau"
    DB_USER: str = "root"
    DB_PASSWORD: str = ""

    JWT_SECRET: str = "ganti_dengan_secret_acak_minimal_32_karakter"
    JWT_ALGORITHM: str = "HS256"
    JWT_EXPIRE_MINUTES: int = 1440

    CORS_ORIGINS: str = "http://localhost:5050,http://127.0.0.1:5050"

    @property
    def database_url(self) -> str:
        """Menyusun URL koneksi SQLAlchemy untuk MySQL/MariaDB via PyMySQL."""
        user = quote_plus(self.DB_USER)
        password = quote_plus(self.DB_PASSWORD)
        auth = f"{user}:{password}" if self.DB_PASSWORD else user
        return (
            f"mysql+pymysql://{auth}@{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}"
            "?charset=utf8mb4"
        )

    @property
    def cors_origins_list(self) -> list[str]:
        """Mengembalikan daftar origin CORS yang diizinkan."""
        origins = [
            origin.strip()
            for origin in self.CORS_ORIGINS.split(",")
            if origin.strip()
        ]
        # Pastikan kedua origin lokal wajib selalu diizinkan sesuai aturan proyek
        for required_origin in ("http://localhost:5050", "http://127.0.0.1:5050"):
            if required_origin not in origins:
                origins.append(required_origin)
        return origins


@lru_cache
def get_settings() -> Settings:
    """Mengembalikan instance Settings yang di-cache."""
    return Settings()


settings = get_settings()
