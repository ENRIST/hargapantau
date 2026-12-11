"""Unit test untuk service konversi satuan beli praktis (unit_converter.py)."""

from datetime import date, timedelta
from decimal import Decimal

import pytest
from fastapi import HTTPException

from app.services.unit_converter import (
    convert_to_standard_price,
    validate_observation_date,
)


@pytest.mark.parametrize(
    ("harga_input", "satuan_input", "expected"),
    [
        (Decimal("1500"), "100g", Decimal("15000.00")),
        (Decimal("3750"), "250g", Decimal("15000.00")),
        (Decimal("7500"), "500g", Decimal("15000.00")),
        (Decimal("15000"), "1kg", Decimal("15000.00")),
    ],
)
def test_convert_kg_units(harga_input: Decimal, satuan_input: str, expected: Decimal) -> None:
    result = convert_to_standard_price(
        harga_input=harga_input,
        satuan_input=satuan_input,
        satuan_baku="kg",
        tanggal_amati=date.today(),
    )
    assert result == expected


@pytest.mark.parametrize(
    ("harga_input", "satuan_input", "expected"),
    [
        (Decimal("4500"), "250ml", Decimal("18000.00")),
        (Decimal("9000"), "500ml", Decimal("18000.00")),
        (Decimal("18000"), "1L", Decimal("18000.00")),
        (Decimal("35500"), "2L", Decimal("17750.00")),
    ],
)
def test_convert_liter_units(harga_input: Decimal, satuan_input: str, expected: Decimal) -> None:
    result = convert_to_standard_price(
        harga_input=harga_input,
        satuan_input=satuan_input,
        satuan_baku="liter",
        tanggal_amati=date.today(),
    )
    assert result == expected


@pytest.mark.parametrize(
    ("satuan_input", "satuan_baku"),
    [
        ("250ml", "kg"),
        ("1L", "kg"),
        ("500g", "liter"),
        ("1kg", "liter"),
        ("ons", "kg"),
    ],
)
def test_mismatched_unit_returns_422(satuan_input: str, satuan_baku: str) -> None:
    with pytest.raises(HTTPException) as exc_info:
        convert_to_standard_price(
            harga_input=Decimal("10000"),
            satuan_input=satuan_input,
            satuan_baku=satuan_baku,
            tanggal_amati=date.today(),
        )
    assert exc_info.value.status_code == 422


@pytest.mark.parametrize("invalid_price", [Decimal("0"), Decimal("-1000")])
def test_non_positive_price_returns_422(invalid_price: Decimal) -> None:
    with pytest.raises(HTTPException) as exc_info:
        convert_to_standard_price(
            harga_input=invalid_price,
            satuan_input="1kg",
            satuan_baku="kg",
            tanggal_amati=date.today(),
        )
    assert exc_info.value.status_code == 422


def test_future_observation_date_returns_422() -> None:
    today = date(2026, 12, 11)
    besok = today + timedelta(days=1)

    with pytest.raises(HTTPException) as exc_info:
        convert_to_standard_price(
            harga_input=Decimal("15000"),
            satuan_input="1kg",
            satuan_baku="kg",
            tanggal_amati=besok,
            today=today,
        )
    assert exc_info.value.status_code == 422


def test_today_and_past_date_allowed() -> None:
    today = date(2026, 12, 11)
    assert validate_observation_date(today, today=today) == today
    assert validate_observation_date(today - timedelta(days=3), today=today) == today - timedelta(days=3)
