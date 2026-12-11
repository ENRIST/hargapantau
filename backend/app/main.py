"""Titik masuk utama aplikasi FastAPI HargaPantau."""

from fastapi import FastAPI, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy.exc import SQLAlchemyError
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.config import settings
from app.routes import auth, commodities, markets, prices, reports

API_V1_PREFIX = "/api/v1"

app = FastAPI(
    title="HargaPantau API",
    description=(
        "REST API lokal untuk pemantauan harga bahan pokok berbasis partisipasi warga "
        "(Surabaya & Sidoarjo)."
    ),
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

# -----------------------------------------------------------------------------
# Konfigurasi CORS Wajib untuk Flutter Web (port 5050)
# -----------------------------------------------------------------------------
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# -----------------------------------------------------------------------------
# Global Exception Handler (Format Seragam: { "message": "...", "errors": [...] })
# -----------------------------------------------------------------------------


def _translate_http_status_message(status_code: int, detail: str) -> str:
    """Memastikan pesan bawaan Starlette/FastAPI selalu dalam Bahasa Indonesia."""
    default_map = {
        status.HTTP_404_NOT_FOUND: "Endpoint atau sumber daya yang diminta tidak ditemukan.",
        status.HTTP_405_METHOD_NOT_ALLOWED: "Metode HTTP tidak diizinkan untuk endpoint ini.",
    }
    if detail in ("Not Found", "Method Not Allowed"):
        return default_map.get(status_code, detail)
    return detail


def _format_validation_error(err: dict) -> dict[str, str]:
    """Mengubah detail RequestValidationError Pydantic menjadi pesan Bahasa Indonesia."""
    loc_parts = [str(part) for part in err.get("loc", ()) if part != "body"]
    field = ".".join(loc_parts) if loc_parts else "body"
    err_type = err.get("type", "")
    raw_msg = str(err.get("msg", "Nilai tidak valid."))

    if err_type == "missing":
        message = f"Kolom '{field}' wajib diisi."
    elif err_type == "string_too_short":
        min_length = err.get("ctx", {}).get("min_length")
        message = f"Kolom '{field}' minimal {min_length} karakter."
    elif err_type == "string_too_long":
        max_length = err.get("ctx", {}).get("max_length")
        message = f"Kolom '{field}' maksimal {max_length} karakter."
    elif err_type == "value_error" and "email" in field.lower():
        message = "Format alamat email tidak valid."
    elif err_type == "literal_error":
        expected = err.get("ctx", {}).get("expected", "")
        message = f"Nilai kolom '{field}' tidak valid. Pilihan yang diizinkan: {expected}."
    elif err_type == "bool_parsing":
        message = f"Kolom '{field}' harus berupa nilai boolean (true/false)."
    elif err_type == "int_parsing":
        message = f"Kolom '{field}' harus berupa angka bulat."
    elif raw_msg.startswith("Value error, "):
        message = raw_msg.removeprefix("Value error, ")
    else:
        message = raw_msg

    return {"field": field, "message": message}


@app.exception_handler(StarletteHTTPException)
async def http_exception_handler(
    request: Request,
    exc: StarletteHTTPException,
) -> JSONResponse:
    if isinstance(exc.detail, dict):
        message = str(exc.detail.get("message", "Permintaan tidak dapat diproses."))
        errors = exc.detail.get("errors", [])
    else:
        message = _translate_http_status_message(exc.status_code, str(exc.detail))
        errors = []

    return JSONResponse(
        status_code=exc.status_code,
        content={"message": message, "errors": errors},
        headers=exc.headers,
    )


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(
    request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    formatted_errors = [_format_validation_error(err) for err in exc.errors()]
    return JSONResponse(
        status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
        content={
            "message": "Data yang dikirim tidak valid. Periksa kembali isian Anda.",
            "errors": formatted_errors,
        },
    )


@app.exception_handler(SQLAlchemyError)
async def sqlalchemy_exception_handler(
    request: Request,
    exc: SQLAlchemyError,
) -> JSONResponse:
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "message": (
                "Terjadi kesalahan pada koneksi atau operasi database MySQL lokal. "
                "Pastikan layanan MySQL XAMPP berjalan dan skema sudah diimpor."
            ),
            "errors": [],
        },
    )


@app.exception_handler(Exception)
async def unhandled_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "message": "Terjadi kesalahan internal pada server.",
            "errors": [],
        },
    )


# -----------------------------------------------------------------------------
# Health Check & Registrasi Router /api/v1
# -----------------------------------------------------------------------------


@app.get("/health", tags=["Sistem"], summary="Cek status server backend")
def health_check() -> dict[str, str]:
    return {"status": "ok", "service": "hargapantau-api"}


app.include_router(auth.router, prefix=API_V1_PREFIX)
app.include_router(commodities.router, prefix=API_V1_PREFIX)
app.include_router(markets.router, prefix=API_V1_PREFIX)
app.include_router(reports.router, prefix=API_V1_PREFIX)
app.include_router(prices.router, prefix=API_V1_PREFIX)
