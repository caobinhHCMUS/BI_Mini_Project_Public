"""Validate weather deltas; reject invalid keys but load valid rows."""

import os

import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer
if "test" not in globals():
    from mage_ai.data_preparation.decorators import test

from utils.etl import fail_payload, payload_with_context, update_run_metrics
from utils.snapshot import fingerprint_rows, write_state_file


EXPECTED_COLUMNS = ["site_id", "timestamp", "air_temperature", "cloud_coverage", "dew_temperature", "precip_depth_1_hr", "sea_level_pressure", "wind_direction", "wind_speed"]
NUMERIC_COLUMNS = [column for column in EXPECTED_COLUMNS if column not in {"site_id", "timestamp"}]
WEATHER_KEY_COLUMNS = ["site_id", "timestamp"]


@transformer
def standardize_validate_weather(payload, *args, **kwargs):
    try:
        context = payload["context"]
        files = payload["batch_list"].get("batch_file", pd.Series(dtype=str)).tolist()
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        base_dir = os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches")
        validated_dir = os.path.join(base_dir, "_validated", context["run_id"])
        state_dir = os.path.join(base_dir, "_state", context["run_id"])
        os.makedirs(validated_dir, exist_ok=True)
        valid_files, state_files = [], []
        checked = rejected = invalid_site = invalid_timestamp = sequence = 0
        for batch_file in files:
            for chunk in pd.read_csv(batch_file, chunksize=chunk_size):
                missing = sorted(set(EXPECTED_COLUMNS) - set(chunk.columns))
                if missing:
                    raise ValueError(f"Thiếu cột Weather: {missing}")
                chunk = chunk[EXPECTED_COLUMNS].copy()
                chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
                chunk["site_id"] = pd.to_numeric(chunk["site_id"], errors="coerce")
                for column in NUMERIC_COLUMNS:
                    chunk[column] = pd.to_numeric(chunk[column], errors="coerce")
                checked += len(chunk)
                bad_site = chunk["site_id"].isna() | (chunk["site_id"] < 0)
                bad_time = chunk["timestamp"].isna()
                invalid_site += int(bad_site.sum())
                invalid_timestamp += int(bad_time.sum())
                accepted = ~bad_site & ~bad_time
                rejected += int((~accepted).sum())
                clean = chunk.loc[accepted].copy().drop_duplicates(WEATHER_KEY_COLUMNS, keep="last")
                if clean.empty:
                    continue
                clean["site_id"] = clean["site_id"].astype("int64")
                sequence += 1
                output = os.path.join(validated_dir, f"weather_validated_{sequence:05d}.csv")
                clean.to_csv(output, index=False)
                valid_files.append(output)
                state = fingerprint_rows(clean, "weather", WEATHER_KEY_COLUMNS, EXPECTED_COLUMNS)
                state_files.append(write_state_file(state, state_dir, "weather", sequence))
        update_run_metrics(context["run_id"], rejected_rows=rejected)
        return payload_with_context(
            payload,
            batch_list=pd.DataFrame({"batch_file": valid_files}),
            state_files=state_files,
            quality={"checked_rows": checked, "rejected_rows": rejected,
                     "invalid_site_id_rows": invalid_site,
                     "invalid_timestamp_rows": invalid_timestamp},
        )
    except Exception as exc:
        fail_payload(payload, "standardize_validate_weather", exc)
        raise


@test
def test_weather_data_quality(output, *args):
    quality = output["quality"]
    assert quality["checked_rows"] >= quality["rejected_rows"] >= 0
