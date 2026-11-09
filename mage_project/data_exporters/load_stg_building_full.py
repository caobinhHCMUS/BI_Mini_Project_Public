"""Truncate stage.stg_building, then insert the full validated source."""

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_stage_load_metrics
from utils.sqlserver import get_engine


@data_exporter
def load_stg_building_full(payload, **kwargs):
    try:
        df = payload["df"]
        if not isinstance(df, pd.DataFrame):
            raise TypeError("load_stg_building_full yêu cầu DataFrame")
        with get_engine().begin() as conn:
            conn.execute(text("TRUNCATE TABLE stage.stg_building"))
            if not df.empty:
                df.to_sql("stg_building", schema="stage", con=conn, if_exists="append", index=False, chunksize=1000)
        update_stage_load_metrics(payload["context"]["run_id"], len(df), len(df), 0)
        return payload_with_context(payload, loaded_rows=len(df))
    except Exception as exc:
        fail_payload(payload, "load_stg_building_full", exc)
        raise
