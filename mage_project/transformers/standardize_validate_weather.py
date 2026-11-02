import os

import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer
if "test" not in globals():
    from mage_ai.data_preparation.decorators import test

from utils.etl import fail_payload, payload_with_context, update_run_metrics


EXPECTED_COLUMNS = [
    "site_id",
    "timestamp",
    "air_temperature",
    "cloud_coverage",
    "dew_temperature",
    "precip_depth_1_hr",
    "sea_level_pressure",
    "wind_direction",
    "wind_speed",
]
NUMERIC_COLUMNS = [column for column in EXPECTED_COLUMNS if column not in {"site_id", "timestamp"}]


@transformer
def standardize_validate_weather(payload, *args, **kwargs):
    try:
        context = payload["context"]
        batch_list = payload["batch_list"]
        batch_files = (
            batch_list["batch_file"].tolist()
            if isinstance(batch_list, pd.DataFrame)
            and "batch_file" in batch_list.columns
            else []
        )
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        output_dir = os.path.join(
            os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches"),
            "_validated",
            context["run_id"],
        )
        os.makedirs(output_dir, exist_ok=True)
        validated_files = []
        rejected_rows = 0
        checked_rows = 0
        invalid_site_id_rows = 0
        invalid_timestamp_rows = 0

        for batch_file in batch_files:
            output_path = os.path.join(output_dir, os.path.basename(batch_file))
            wrote_header = False
            for chunk in pd.read_csv(batch_file, chunksize=chunk_size):
                missing = sorted(set(EXPECTED_COLUMNS) - set(chunk.columns))
                if missing:
                    raise ValueError(f"Thiếu cột Weather: {missing}")
                chunk = chunk[EXPECTED_COLUMNS].copy()
                chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
                chunk["site_id"] = pd.to_numeric(chunk["site_id"], errors="coerce")
                for column in NUMERIC_COLUMNS:
                    chunk[column] = pd.to_numeric(chunk[column], errors="coerce")
                checked_rows += len(chunk)
                invalid_site_id = chunk["site_id"].isna() | (chunk["site_id"] < 0)
                invalid_timestamp = chunk["timestamp"].isna()
                invalid_site_id_rows += int(invalid_site_id.sum())
                invalid_timestamp_rows += int(invalid_timestamp.sum())
                valid = ~invalid_site_id & ~invalid_timestamp
                rejected_rows += int((~valid).sum())
                chunk = chunk.loc[valid].copy()
                if chunk.empty:
                    continue
                chunk["site_id"] = chunk["site_id"].astype("int64")
                chunk = chunk.drop_duplicates(
                    subset=["site_id", "timestamp"], keep="last"
                )
                chunk.to_csv(
                    output_path,
                    mode="a" if wrote_header else "w",
                    header=not wrote_header,
                    index=False,
                )
                wrote_header = True
            if wrote_header:
                validated_files.append(output_path)

        update_run_metrics(context["run_id"], rejected_rows=rejected_rows)
        print(f"[VALIDATE WEATHER] rejected_rows={rejected_rows}")
        return payload_with_context(
            payload,
            batch_list=pd.DataFrame({"batch_file": validated_files}),
            quality={
                "checked_rows": checked_rows,
                "rejected_rows": rejected_rows,
                "invalid_site_id_rows": invalid_site_id_rows,
                "invalid_timestamp_rows": invalid_timestamp_rows,
            },
        )
    except Exception as exc:
        fail_payload(payload, "standardize_validate_weather", exc)
        raise


@test
def test_weather_data_quality(output, *args):
    """Block invalid Weather business keys before SQL upsert."""
    try:
        quality = output["quality"]
        assert quality["invalid_site_id_rows"] == 0, (
            f"Weather có {quality['invalid_site_id_rows']} site_id rỗng/âm"
        )
        assert quality["invalid_timestamp_rows"] == 0, (
            f"Weather có {quality['invalid_timestamp_rows']} timestamp lỗi"
        )
        assert quality["rejected_rows"] == 0, (
            f"Weather có {quality['rejected_rows']} dòng không hợp lệ"
        )
    except (AssertionError, KeyError, TypeError) as exc:
        fail_payload(output, "test_weather_data_quality", exc)
        raise
