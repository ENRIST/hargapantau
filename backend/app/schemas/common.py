"""Skema respons umum dan format error JSON seragam."""

from typing import Any

from pydantic import BaseModel, Field


class ErrorItem(BaseModel):
    """Detail satuan kesalahan validasi atau bisnis."""

    field: str | None = None
    message: str


class ErrorResponse(BaseModel):
    """Format error JSON seragam sesuai spesifikasi PRD."""

    message: str
    errors: list[Any] = Field(default_factory=list)


class MessageResponse(BaseModel):
    """Respons pesan sederhana."""

    message: str
