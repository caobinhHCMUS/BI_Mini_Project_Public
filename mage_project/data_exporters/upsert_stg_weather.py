"""Upsert monthly weather batches into stage.stg_weather using SQL Server MERGE."""

import os
import uuid

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_stage_load_metrics
from utils.sqlserver import get_engine


WEATHER_COLUMNS = [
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
WEATHER_NUMERIC_COLUMNS = [column for column in WEATHER_COLUMNS if column not in {"site_id", "timestamp"}]


def _merge_weather_chunk(conn, df):
    if df.empty:
        return 0, 0, []

    df = df.drop_duplicates(subset=["site_id", "timestamp"], keep="last")
    temp_table = f"weather_batch_{uuid.uuid4().hex[:16]}"
    try:
        df.to_sql(
            name=temp_table,
            schema="stage",
            con=conn,
            if_exists="fail",
            index=False,
            chunksize=1000,
        )
        result = conn.execute(
            text(
                f"""
                MERGE stage.stg_weather AS target
                USING stage.[{temp_table}] AS source
                  ON target.site_id = source.site_id
                 AND target.[timestamp] = source.[timestamp]
                WHEN MATCHED THEN
                    UPDATE SET target.air_temperature = source.air_temperature,
                               target.cloud_coverage = source.cloud_coverage,
                               target.dew_temperature = source.dew_temperature,
                               target.precip_depth_1_hr = source.precip_depth_1_hr,
                               target.sea_level_pressure = source.sea_level_pressure,
                               target.wind_direction = source.wind_direction,
                               target.wind_speed = source.wind_speed
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT (site_id, [timestamp], air_temperature, cloud_coverage,
                            dew_temperature, precip_depth_1_hr, sea_level_pressure,
                            wind_direction, wind_speed)
                    VALUES (source.site_id, source.[timestamp], source.air_temperature,
                            source.cloud_coverage, source.dew_temperature,
                            source.precip_depth_1_hr, source.sea_level_pressure,
                            source.wind_direction, source.wind_speed)
                OUTPUT $action AS merge_action, inserted.row_id AS row_id;
                """
            )
        )
        merge_rows = result.all()
    finally:
        conn.execute(text(f"DROP TABLE IF EXISTS stage.[{temp_table}]"))
    updated_row_ids = [int(row_id) for action, row_id in merge_rows if action == "UPDATE"]
    return sum(action == "INSERT" for action, _ in merge_rows), len(updated_row_ids), updated_row_ids


@data_exporter
def upsert_stg_weather(payload, **kwargs):
    try:
        batch_list = payload["batch_list"]
        batch_files = (
            batch_list["batch_file"].tolist()
            if isinstance(batch_list, pd.DataFrame)
            and "batch_file" in batch_list.columns
            else []
        )
        chunk_size = int(
            kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000"))
        )
        inserted_rows = updated_rows = 0
        updated_row_ids = []
        with get_engine().begin() as conn:
            for batch_file in sorted(batch_files):
                for df in pd.read_csv(batch_file, chunksize=chunk_size):
                    missing = sorted(set(WEATHER_COLUMNS) - set(df.columns))
                    if missing:
                        raise ValueError(f"Thiếu cột trong batch Weather: {missing}")
                    df = df[WEATHER_COLUMNS].copy()
                    df["timestamp"] = pd.to_datetime(df["timestamp"], errors="raise")
                    df["site_id"] = pd.to_numeric(
                        df["site_id"], errors="raise"
                    ).astype("int64")
                    for column in WEATHER_NUMERIC_COLUMNS:
                        df[column] = pd.to_numeric(df[column], errors="coerce")
                    batch_inserted, batch_updated, batch_row_ids = _merge_weather_chunk(conn, df)
                    inserted_rows += batch_inserted
                    updated_rows += batch_updated
                    updated_row_ids.extend(batch_row_ids)
                print(f"[WEATHER UPSERT] {os.path.basename(batch_file)} hoàn tất")

        total_rows = inserted_rows + updated_rows
        update_stage_load_metrics(
            payload["context"]["run_id"],
            total_rows,
            inserted_rows,
            updated_rows,
            updated_row_ids,
        )
        print(f"Weather Upsert hoàn tất; tổng số dòng xử lý: {total_rows}")
        return payload_with_context(payload, loaded_rows=total_rows)
    except Exception as exc:
        fail_payload(payload, "upsert_stg_weather", exc)
        raise
