import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer
if "test" not in globals():
    from mage_ai.data_preparation.decorators import test

from utils.etl import fail_payload, payload_with_context, update_run_metrics
from utils.snapshot import fingerprint_rows


EXPECTED_COLUMNS = [
    "site_id",
    "building_id",
    "primary_use",
    "square_feet",
    "year_built",
    "floor_count",
]


@transformer
def standardize_validate_building(payload, *args, **kwargs):
    try:
        df = payload["df"].copy()
        # A second incremental run with an unchanged source legitimately has
        # no delta.  Normalize that empty frame so downstream validation,
        # fingerprinting and the stage exporter can finish successfully.
        if df.empty:
            df = pd.DataFrame(columns=EXPECTED_COLUMNS)
        missing = sorted(set(EXPECTED_COLUMNS) - set(df.columns))
        if missing:
            raise ValueError(f"Thiếu cột Building: {missing}")
        df = df[EXPECTED_COLUMNS].copy()

        for column in ["site_id", "building_id"]:
            df[column] = pd.to_numeric(df[column], errors="coerce").astype("Int64")
        for column in ["square_feet", "year_built", "floor_count"]:
            df[column] = pd.to_numeric(df[column], errors="coerce").astype("Int64")

        if df["building_id"].isna().any():
            raise ValueError("building_id không được NULL")
        if df["building_id"].duplicated().any():
            raise ValueError("building_metadata.csv có building_id bị trùng")

        update_run_metrics(payload["context"]["run_id"], selected_rows=len(df))
        print(f"[VALIDATE BUILDING] {len(df)} dòng hợp lệ")
        return payload_with_context(
            payload, df=df,
            source_state=fingerprint_rows(df, "building_metadata", ["building_id"], EXPECTED_COLUMNS),
            loaded_rows=0,
        )
    except Exception as exc:
        fail_payload(payload, "standardize_validate_building", exc)
        raise


@test
def test_building_data_quality(output, *args):
    """Stop the pipeline when mandatory building keys are null or duplicated."""
    try:
        df = output["df"]
        assert isinstance(df, pd.DataFrame), "Output Building phải là DataFrame"
        assert df["building_id"].notna().all(), "building_id không được NULL"
        assert not df["building_id"].duplicated().any(), "building_id không được trùng"
        assert df["site_id"].notna().all(), "site_id không được NULL"
        assert (df["building_id"] >= 0).all(), "building_id không được âm"
        assert (df["site_id"] >= 0).all(), "site_id không được âm"
    except (AssertionError, KeyError, TypeError) as exc:
        fail_payload(output, "test_building_data_quality", exc)
        raise
