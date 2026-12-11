"""Service konversi satuan beli praktis ke satuan baku (kg atau liter)."""

from datetime import date
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP

from fastapi import HTTPException, status

CONVERSION_FACTORS: dict[str, dict[str, Decimal]] = {
    "kg": {
        "100g": Decimal("10"),
        "250g": Decimal("4"),
        "500g": Decimal("2"),
        "1kg": Decimal("1"),
    },
    "liter": {
        "250ml": Decimal("4"),
        "500ml": Decimal("2"),
        "1L": Decimal("1"),
        "2L": Decimal("0.5"),
    },
}


def _raise_422(message: str, field: str) -> None:
    raise HTTPException(
        status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
        detail={
            "message": message,
            "errors": [{"field": field, "message": message}],
        },
    )


def validate_observation_date(
    tanggal_amati: date,
    today: date | None = None,
) -> date:
    """Memastikan tanggal amati tidak berada di masa depan (FR-12)."""
    reference_today = today or date.today()
    if tanggal_amati > reference_today:
        _raise_422(
            "Tanggal amati tidak boleh melebihi hari ini.",
            field="tanggal_amati",
        )
    return tanggal_amati


def convert_to_standard_price(
    harga_input: Decimal | float | int,
    satuan_input: str,
    satuan_baku: str,
    tanggal_amati: date | None = None,
    today: date | None = None,
) -> Decimal:
    """Mengonversi harga beli ke satuan baku (`kg` atau `liter`) dengan presisi 2 desimal.

    Mengembalikan HTTP 422 apabila:
    - `harga_input <= 0`,
    - `satuan_input` tidak cocok dengan `satuan_baku`, atau
    - `tanggal_amati` melebihi hari ini.
    """
    if tanggal_amati is not None:
        validate_observation_date(tanggal_amati=tanggal_amati, today=today)

    try:
        nominal = Decimal(str(harga_input))
    except (InvalidOperation, ValueError):
        _raise_422("Nominal harga beli tidak valid.", field="harga_input")

    if nominal <= Decimal("0"):
        _raise_422("Harga beli harus lebih besar dari 0.", field="harga_input")

    satuan_baku_clean = satuan_baku.strip()
    if satuan_baku_clean not in CONVERSION_FACTORS:
        _raise_422(
            f"Satuan baku '{satuan_baku_clean}' tidak dikenali oleh sistem.",
            field="satuan_baku",
        )

    satuan_input_clean = satuan_input.strip()
    allowed_units = CONVERSION_FACTORS[satuan_baku_clean]
    if satuan_input_clean not in allowed_units:
        opsi_str = ", ".join(allowed_units.keys())
        _raise_422(
            (
                f"Satuan beli '{satuan_input_clean}' tidak cocok dengan satuan baku "
                f"'{satuan_baku_clean}'. Pilihan yang sesuai: {opsi_str}."
            ),
            field="satuan_input",
        )

    factor = allowed_units[satuan_input_clean]
    converted = (nominal * factor).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    return converted
