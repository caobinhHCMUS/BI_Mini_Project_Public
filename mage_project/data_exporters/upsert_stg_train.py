"""Merge snapshot deltas into stage.stg_train."""

import os
import uuid

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_stage_load_metrics
from utils.sqlserver import get_engine


TRAIN_COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]


def _merge_train_chunk(conn, df):
    if df.empty:
        return 0, 0, []
    temp_table = f"train_batch_{uuid.uuid4().hex[:16]}"
    try:
        df.to_sql(temp_table, schema="stage", con=conn, if_exists="fail", index=False, chunksize=1000)
        result = conn.execute(text(f"""
            MERGE stage.stg_train AS target
            USING stage.[{temp_table}] AS source
              ON target.building_id = source.building_id
             AND target.meter = source.meter
             AND target.[timestamp] = source.[timestamp]
            WHEN MATCHED THEN UPDATE SET target.meter_reading = source.meter_reading
            WHEN NOT MATCHED BY TARGET THEN
                INSERT (building_id, meter, [timestamp], meter_reading)
                VALUES (source.building_id, source.meter, source.[timestamp], source.meter_reading)
            OUTPUT $action AS merge_action, inserted.row_id AS row_id;
        """))
        merge_rows = result.all()
    finally:
        conn.execute(text(f"DROP TABLE IF EXISTS stage.[{temp_table}]"))
    updated_row_ids = [int(row_id) for action, row_id in merge_rows if action == "UPDATE"]
    return sum(action == "INSERT" for action, _ in merge_rows), len(updated_row_ids), updated_row_ids


@data_exporter
def upsert_stg_train(payload, **kwargs):
    try:
        files = payload["batch_list"].get("batch_file", pd.Series(dtype=str)).tolist()
        chunk_size = int(kwargs.get("chunk_size", os.getenv("TRAIN_CHUNK_SIZE", "500000")))
        inserted = updated = 0
        updated_row_ids = []
        with get_engine().begin() as conn:
            for batch_file in files:
                for df in pd.read_csv(batch_file, chunksize=chunk_size):
                    batch_inserted, batch_updated, batch_row_ids = _merge_train_chunk(conn, df[TRAIN_COLUMNS])
                    inserted += batch_inserted
                    updated += batch_updated
                    updated_row_ids.extend(batch_row_ids)
        total = inserted + updated
        update_stage_load_metrics(
            payload["context"]["run_id"], total, inserted, updated, updated_row_ids
        )
        return payload_with_context(payload, loaded_rows=total)
    except Exception as exc:
        fail_payload(payload, "upsert_stg_train", exc)
        raise
