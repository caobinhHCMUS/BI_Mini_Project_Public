"""Materialize every weather_train.csv row for a full load."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, payload_with_context, update_run_metrics, update_source_files


COLUMNS = ["site_id", "timestamp", "air_temperature", "cloud_coverage", "dew_temperature", "precip_depth_1_hr", "sea_level_pressure", "wind_direction", "wind_speed"]


@data_loader
def load_weather_full(etl_context, *args, **kwargs):
    try:
        path = kwargs.get("source_path", os.getenv("WEATHER_FILE", "/home/src/data/landing/weather_train.csv"))
        base_dir = os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches")
        run_dir = os.path.join(base_dir, "_full", etl_context["run_id"])
        os.makedirs(run_dir, exist_ok=True)
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        files, total = [], 0
        for number, chunk in enumerate(pd.read_csv(path, chunksize=chunk_size), start=1):
            missing = sorted(set(COLUMNS) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột Weather: {missing}")
            output = os.path.join(run_dir, f"weather_full_{number:05d}.csv")
            chunk[COLUMNS].to_csv(output, index=False)
            files.append(output)
            total += len(chunk)
        update_source_files(etl_context["run_id"], path)
        update_run_metrics(etl_context["run_id"], source_rows=total, selected_rows=total)
        return payload_with_context({"context": etl_context}, batch_list=pd.DataFrame({"batch_file": files}))
    except Exception as exc:
        fail_payload(etl_context, "load_weather_full", exc)
        raise
