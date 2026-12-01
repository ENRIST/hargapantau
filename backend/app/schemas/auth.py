"""Skema Pydantic untuk modul autentikasi (register, login, profil)."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator


class RegisterRequest(BaseModel):
    """Payload pendaftaran akun baru (role selalu otomatis 'warga')."""

    nama: str = Field(..., min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(..., min_length=6, max_length=72)

    @field_validator("nama")
    @classmethod
    def validate_nama(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nama wajib diisi minimal 2 karakter.")
        return cleaned

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()

    @field_validator("password")
    @classmethod
    def validate_password(cls, value: str) -> str:
        if len(value.strip()) < 6:
            raise ValueError("Password wajib terdiri dari minimal 6 karakter.")
        if len(value.encode("utf-8")) > 72:
            raise ValueError("Password maksimal 72 byte.")
        return value


class LoginRequest(BaseModel):
    """Payload login pengguna."""

    email: EmailStr
    password: str = Field(..., min_length=1, max_length=72)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()


class UserResponse(BaseModel):
    """Representasi publik profil pengguna tanpa password_hash."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    email: str
    role: Literal["warga", "admin"]
    created_at: datetime


class TokenResponse(BaseModel):
    """Respons login berisi token JWT dan data pengguna."""

    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserResponse
