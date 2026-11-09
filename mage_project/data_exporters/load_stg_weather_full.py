"""Truncate stage.stg_weather, then insert all validated weather rows."""

import os

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_stage_load_metrics
from utils.sqlserver import get_engine


@data_exporter
def load_stg_weather_full(payload, **kwargs):
    try:
        files = payload["batch_list"].get("batch_file", pd.Series(dtype=str)).tolist()
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        total = 0
        with get_engine().begin() as conn:
            conn.execute(text("TRUNCATE TABLE stage.stg_weather"))
            for path in files:
                for df in pd.read_csv(path, chunksize=chunk_size):
                    df.to_sql("stg_weather", schema="stage", con=conn, if_exists="append", index=False, chunksize=1000)
                    total += len(df)
        update_stage_load_metrics(payload["context"]["run_id"], total, total, 0)
        return payload_with_context(payload, loaded_rows=total)
    except Exception as exc:
        fail_payload(payload, "load_stg_weather_full", exc)
        raise
