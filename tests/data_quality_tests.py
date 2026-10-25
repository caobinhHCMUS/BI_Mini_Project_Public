import pandas as pd


def validate_building_metadata(df: pd.DataFrame) -> None:
    assert df is not None, "Building DataFrame is None."
    assert not df.empty, "Building DataFrame is empty."

    assert "building_id" in df.columns, "Missing 'building_id' column."
    assert df["building_id"].notnull().all(), "Found NULL values in building_id."
    assert df["building_id"].is_unique, "Found duplicate building_id records."

    assert "square_feet" in df.columns, "Missing 'square_feet' column."
    assert (df["square_feet"] > 0).all(), "Found non-positive square_feet values."


def validate_energy_batch(df: pd.DataFrame) -> None:
    assert df is not None, "Energy DataFrame is None."
    assert not df.empty, "Energy batch is empty."

    assert "building_id" in df.columns, "Missing 'building_id' column."
    assert df["building_id"].notnull().all(), "Found NULL values in building_id."

    assert "meter" in df.columns, "Missing 'meter' column."
    assert df["meter"].isin([0, 1, 2, 3]).all(), "Invalid meter identifier (must be 0, 1, 2, or 3)."

    assert "meter_reading" in df.columns, "Missing 'meter_reading' column."
    assert (df["meter_reading"] >= 0).all(), "Found negative meter_reading values."


def validate_weather_batch(df: pd.DataFrame) -> None:
    assert df is not None, "Weather DataFrame is None."
    assert not df.empty, "Weather batch is empty."

    assert "site_id" in df.columns, "Missing 'site_id' column."
    assert df["site_id"].notnull().all(), "Found NULL values in site_id."

    if "air_temperature" in df.columns:
        valid_temps = df["air_temperature"].dropna()
        if not valid_temps.empty:
            assert (valid_temps >= -50).all() and (valid_temps <= 65).all(), (
                "air_temperature values outside plausible range (-50°C to 65°C)."
            )

    if "precip_depth_1_hr" in df.columns:
        valid_precip = df["precip_depth_1_hr"].dropna()
        if not valid_precip.empty:
            # -1 indicates trace precipitation in ASHRAE dataset; values below -1 are invalid
            assert (valid_precip >= -1).all(), "precip_depth_1_hr contains invalid values < -1."
