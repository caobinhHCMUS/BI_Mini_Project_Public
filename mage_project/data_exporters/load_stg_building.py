"""Merge building snapshot deltas into stage.stg_building."""

import uuid

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_stage_load_metrics
from utils.sqlserver import get_engine


@data_exporter
def load_stg_building(payload, **kwargs):
    try:
        df = payload["df"]
        if not isinstance(df, pd.DataFrame):
            raise TypeError("load_stg_building yêu cầu DataFrame trong payload")
        merge_rows = []
        if not df.empty:
            temp_table = f"building_batch_{uuid.uuid4().hex[:16]}"
            with get_engine().begin() as conn:
                try:
                    df.to_sql(temp_table, schema="stage", con=conn, if_exists="fail", index=False)
                    result = conn.execute(text(f"""
                        MERGE stage.stg_building AS target
                        USING stage.[{temp_table}] AS source ON target.building_id = source.building_id
                        WHEN MATCHED THEN UPDATE SET site_id = source.site_id, primary_use = source.primary_use,
                            square_feet = source.square_feet, year_built = source.year_built,
                            floor_count = source.floor_count
                        WHEN NOT MATCHED BY TARGET THEN
                            INSERT (site_id, building_id, primary_use, square_feet, year_built, floor_count)
                            VALUES (source.site_id, source.building_id, source.primary_use,
                                    source.square_feet, source.year_built, source.floor_count)
                        OUTPUT $action AS merge_action, inserted.row_id AS row_id;
                    """))
                    merge_rows = result.all()
                finally:
                    conn.execute(text(f"DROP TABLE IF EXISTS stage.[{temp_table}]"))
        inserted_rows = sum(action == "INSERT" for action, _ in merge_rows)
        updated_row_ids = [int(row_id) for action, row_id in merge_rows if action == "UPDATE"]
        updated_rows = len(updated_row_ids)
        total_rows = inserted_rows + updated_rows
        update_stage_load_metrics(
            payload["context"]["run_id"], total_rows, inserted_rows, updated_rows,
            updated_row_ids,
        )
        return payload_with_context(payload, loaded_rows=total_rows)
    except Exception as exc:
        fail_payload(payload, "load_stg_building", exc)
        raise
