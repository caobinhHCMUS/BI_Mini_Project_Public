"""Extract only new or changed rows from weather_train.csv."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, payload_with_context, update_run_metrics, update_source_files
from utils.snapshot import select_new_or_changed


WEATHER_COLUMNS = ["site_id", "timestamp", "air_temperature", "cloud_coverage", "dew_temperature", "precip_depth_1_hr", "sea_level_pressure", "wind_direction", "wind_speed"]
WEATHER_KEY_COLUMNS = ["site_id", "timestamp"]


@data_loader
def load_weather_incremental(etl_context, *args, **kwargs):
    try:
        source_path = kwargs.get("source_path", os.getenv("WEATHER_FILE", "/home/src/data/landing/weather_train.csv"))
        batch_dir = kwargs.get("batch_dir", os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches"))
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        run_dir = os.path.join(batch_dir, etl_context["run_id"])
        os.makedirs(run_dir, exist_ok=True)
        files, source_rows, selected_rows = [], 0, 0
        for sequence, chunk in enumerate(pd.read_csv(source_path, chunksize=chunk_size), start=1):
            missing = sorted(set(WEATHER_COLUMNS) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột trong weather_train.csv: {missing}")
            chunk = chunk[WEATHER_COLUMNS].copy()
            chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
            for column in WEATHER_COLUMNS:
                if column not in {"site_id", "timestamp"}:
                    chunk[column] = pd.to_numeric(chunk[column], errors="coerce")
            chunk["site_id"] = pd.to_numeric(chunk["site_id"], errors="coerce")
            source_rows += len(chunk)
            delta, _ = select_new_or_changed(chunk, "weather", WEATHER_KEY_COLUMNS, WEATHER_COLUMNS)
            if delta.empty:
                continue
            output = os.path.join(run_dir, f"weather_delta_{sequence:05d}.csv")
            delta.to_csv(output, index=False)
            files.append(output)
            selected_rows += len(delta)
        update_source_files(etl_context["run_id"], source_path)
        update_run_metrics(etl_context["run_id"], source_rows=source_rows, selected_rows=selected_rows)
        return payload_with_context({"context": etl_context}, batch_list=pd.DataFrame({"batch_file": files}))
    except Exception as exc:
        fail_payload(etl_context, "load_weather_incremental", exc)
        raise
