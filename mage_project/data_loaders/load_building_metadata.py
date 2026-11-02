"""Mage Data Loader for the ASHRAE building metadata full load."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, update_run_metrics, update_source_files


@data_loader
def load_building_metadata(etl_context, *args, **kwargs):
    try:
        file_path = kwargs.get(
            "file_path",
            os.getenv("BUILDING_FILE", "/home/src/data/landing/building_metadata.csv"),
        )
        chunk_size = int(
            kwargs.get("chunk_size", os.getenv("BUILDING_CHUNK_SIZE", "10000"))
        )
        expected_columns = [
            "site_id",
            "building_id",
            "primary_use",
            "square_feet",
            "year_built",
            "floor_count",
        ]

        chunks = []
        for chunk in pd.read_csv(file_path, chunksize=chunk_size):
            missing = sorted(set(expected_columns) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột trong building_metadata.csv: {missing}")
            chunks.append(chunk[expected_columns].copy())

        if not chunks:
            raise ValueError(f"File rỗng hoặc không đọc được: {file_path}")

        df = pd.concat(chunks, ignore_index=True)
        update_source_files(etl_context["run_id"], file_path)
        update_run_metrics(etl_context["run_id"], source_rows=len(df))
        print(f"Đọc {len(df)} dòng từ {file_path}")
        return {"context": etl_context, "df": df}
    except Exception as exc:
        fail_payload(etl_context, "load_building_metadata", exc)
        raise
