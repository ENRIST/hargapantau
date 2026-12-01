"""Router autentikasi: /api/v1/auth/* (FR-01 s.d. FR-06)."""

from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.controllers import auth_controller
from app.core.database import get_db
from app.core.security import get_current_user
from app.models.user import User
from app.schemas.auth import LoginRequest, RegisterRequest, TokenResponse, UserResponse

router = APIRouter(prefix="/auth", tags=["Autentikasi"])


@router.post(
    "/register",
    response_model=UserResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Daftar akun warga baru",
)
def register(
    payload: RegisterRequest,
    db: Session = Depends(get_db),
) -> UserResponse:
    return auth_controller.register_user(payload=payload, db=db)


@router.post(
    "/login",
    response_model=TokenResponse,
    status_code=status.HTTP_200_OK,
    summary="Masuk dan dapatkan token JWT",
)
def login(
    payload: LoginRequest,
    db: Session = Depends(get_db),
) -> TokenResponse:
    return auth_controller.login_user(payload=payload, db=db)


@router.get(
    "/me",
    response_model=UserResponse,
    status_code=status.HTTP_200_OK,
    summary="Lihat profil dan role pengguna aktif",
)
def me(
    current_user: User = Depends(get_current_user),
) -> UserResponse:
    return auth_controller.get_active_profile(current_user=current_user)
