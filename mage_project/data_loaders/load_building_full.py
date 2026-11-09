"""Read the complete building source for a truncate-and-insert load."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, update_run_metrics, update_source_files


COLUMNS = ["site_id", "building_id", "primary_use", "square_feet", "year_built", "floor_count"]


@data_loader
def load_building_full(etl_context, *args, **kwargs):
    try:
        path = kwargs.get("file_path", os.getenv("BUILDING_FILE", "/home/src/data/landing/building_metadata.csv"))
        chunks = [chunk[COLUMNS].copy() for chunk in pd.read_csv(path, chunksize=int(os.getenv("BUILDING_CHUNK_SIZE", "10000")))]
        if not chunks:
            raise ValueError("building_metadata.csv rỗng")
        df = pd.concat(chunks, ignore_index=True)
        update_source_files(etl_context["run_id"], path)
        update_run_metrics(etl_context["run_id"], source_rows=len(df), selected_rows=len(df))
        return {"context": etl_context, "df": df}
    except Exception as exc:
        fail_payload(etl_context, "load_building_full", exc)
        raise
