"""Mage Data Exporter for the ASHRAE building metadata full load."""

import pandas as pd
if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter
from sqlalchemy import text

from utils.etl import fail_payload, payload_with_context, update_run_metrics
from utils.sqlserver import get_engine


@data_exporter
def load_stg_building(payload, **kwargs):
    try:
        df = payload["df"]
        if not isinstance(df, pd.DataFrame):
            raise TypeError("load_stg_building yêu cầu DataFrame trong payload")

        with get_engine().begin() as conn:
            conn.execute(text("DELETE FROM stage.stg_building"))
            if not df.empty:
                df.to_sql(
                    name="stg_building",
                    schema="stage",
                    con=conn,
                    if_exists="append",
                    index=False,
                    chunksize=1000,
                )

        update_run_metrics(payload["context"]["run_id"], loaded_rows=len(df))
        print(f"Full Load hoàn tất: {len(df)} dòng -> stage.stg_building")
        return payload_with_context(payload, loaded_rows=len(df))
    except Exception as exc:
        fail_payload(payload, "load_stg_building", exc)
        raise
