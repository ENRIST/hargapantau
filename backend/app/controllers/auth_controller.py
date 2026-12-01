"""Controller autentikasi: registrasi, login JWT, dan profil pengguna."""

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import create_access_token, hash_password, verify_password
from app.models.user import User
from app.schemas.auth import LoginRequest, RegisterRequest, TokenResponse, UserResponse


def register_user(payload: RegisterRequest, db: Session) -> UserResponse:
    """Mendaftarkan pengguna baru dengan role default 'warga' (FR-01, FR-03)."""
    existing = db.scalar(
        select(User).where(func.lower(User.email) == payload.email.lower())
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email sudah terdaftar. Gunakan email lain atau silakan login.",
        )

    user = User(
        nama=payload.nama,
        email=payload.email,
        password_hash=hash_password(payload.password),
        role="warga",
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email sudah terdaftar. Gunakan email lain atau silakan login.",
        ) from exc

    db.refresh(user)
    return UserResponse.model_validate(user)


def login_user(payload: LoginRequest, db: Session) -> TokenResponse:
    """Memverifikasi kredensial pengguna dan menerbitkan token JWT (FR-02)."""
    user = db.scalar(
        select(User).where(func.lower(User.email) == payload.email.lower())
    )
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email atau password tidak sesuai.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    access_token, expires_in = create_access_token(
        user_id=user.id,
        email=user.email,
        role=user.role,
    )
    return TokenResponse(
        access_token=access_token,
        token_type="bearer",
        expires_in=expires_in,
        user=UserResponse.model_validate(user),
    )


def get_active_profile(current_user: User) -> UserResponse:
    """Mengembalikan profil dan role pengguna yang sedang login."""
    return UserResponse.model_validate(current_user)
