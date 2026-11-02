"""Upsert monthly energy batches into stage.stg_energy using SQL Server MERGE."""

import os
import uuid

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_run_metrics
from utils.sqlserver import get_engine


ENERGY_COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]


def _merge_energy_chunk(conn, df):
    if df.empty:
        return 0

    df = df.drop_duplicates(
        subset=["building_id", "meter", "timestamp"], keep="last"
    )
    temp_table = f"energy_batch_{uuid.uuid4().hex[:16]}"
    try:
        df.to_sql(
            name=temp_table,
            schema="stage",
            con=conn,
            if_exists="fail",
            index=False,
            chunksize=1000,
        )
        conn.execute(
            text(
                f"""
                MERGE stage.stg_energy AS target
                USING stage.[{temp_table}] AS source
                  ON target.building_id = source.building_id
                 AND target.meter = source.meter
                 AND target.[timestamp] = source.[timestamp]
                WHEN MATCHED THEN
                    UPDATE SET target.meter_reading = source.meter_reading
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT (building_id, meter, [timestamp], meter_reading)
                    VALUES (source.building_id, source.meter,
                            source.[timestamp], source.meter_reading);
                """
            )
        )
    finally:
        conn.execute(text(f"DROP TABLE IF EXISTS stage.[{temp_table}]"))
    return len(df)


@data_exporter
def upsert_stg_energy(payload, **kwargs):
    try:
        batch_list = payload["batch_list"]
        batch_files = (
            batch_list["batch_file"].tolist()
            if isinstance(batch_list, pd.DataFrame)
            and "batch_file" in batch_list.columns
            else []
        )
        chunk_size = int(
            kwargs.get("chunk_size", os.getenv("ENERGY_CHUNK_SIZE", "500000"))
        )
        total_rows = 0
        with get_engine().begin() as conn:
            for batch_file in sorted(batch_files):
                for df in pd.read_csv(batch_file, chunksize=chunk_size):
                    missing = sorted(set(ENERGY_COLUMNS) - set(df.columns))
                    if missing:
                        raise ValueError(f"Thiếu cột trong batch Energy: {missing}")
                    df = df[ENERGY_COLUMNS].copy()
                    df["timestamp"] = pd.to_datetime(df["timestamp"], errors="raise")
                    df["building_id"] = pd.to_numeric(
                        df["building_id"], errors="raise"
                    ).astype("int64")
                    df["meter"] = pd.to_numeric(df["meter"], errors="raise").astype("int64")
                    df["meter_reading"] = pd.to_numeric(
                        df["meter_reading"], errors="coerce"
                    )
                    total_rows += _merge_energy_chunk(conn, df)
                print(f"[ENERGY UPSERT] {os.path.basename(batch_file)} hoàn tất")

        update_run_metrics(payload["context"]["run_id"], loaded_rows=total_rows)
        print(f"Energy Upsert hoàn tất; tổng số dòng xử lý: {total_rows}")
        return payload_with_context(payload, loaded_rows=total_rows)
    except Exception as exc:
        fail_payload(payload, "upsert_stg_energy", exc)
        raise
