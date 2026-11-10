"""Materialize every train.csv row for a full load."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, payload_with_context, update_run_metrics, update_source_files


COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]


def _read_train_chunks(path: str, chunk_size: int):
    """Read standard CSVs and the row-quoted train.csv supplied to this project."""
    with open(path, "r", encoding="utf-8-sig") as source_file:
        header = source_file.readline().strip()
    row_quoted = header == f'"{",".join(COLUMNS)}"'

    if row_quoted:
        reader = pd.read_csv(
            path,
            header=None,
            skiprows=1,
            names=COLUMNS,
            quotechar="\0",
            dtype="string",
            chunksize=chunk_size,
            encoding="utf-8-sig",
        )
    else:
        reader = pd.read_csv(path, chunksize=chunk_size, encoding="utf-8-sig")

    for chunk in reader:
        if row_quoted:
            for column in COLUMNS:
                chunk[column] = chunk[column].str.strip('"')
        yield chunk


@data_loader
def load_train_full(etl_context, *args, **kwargs):
    try:
        path = kwargs.get("source_path", os.getenv("TRAIN_FILE", "/home/src/data/landing/train.csv"))
        base_dir = os.getenv("TRAIN_BATCH_DIR", "/home/src/data/train_batches")
        run_dir = os.path.join(base_dir, "_full", etl_context["run_id"])
        os.makedirs(run_dir, exist_ok=True)
        chunk_size = int(kwargs.get("chunk_size", os.getenv("TRAIN_CHUNK_SIZE", "500000")))
        files, total = [], 0
        for number, chunk in enumerate(_read_train_chunks(path, chunk_size), start=1):
            missing = sorted(set(COLUMNS) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột Train: {missing}")
            output = os.path.join(run_dir, f"train_full_{number:05d}.csv")
            chunk[COLUMNS].to_csv(output, index=False)
            files.append(output)
            total += len(chunk)
        update_source_files(etl_context["run_id"], path)
        update_run_metrics(etl_context["run_id"], source_rows=total, selected_rows=total)
        return payload_with_context({"context": etl_context}, batch_list=pd.DataFrame({"batch_file": files}))
    except Exception as exc:
        fail_payload(etl_context, "load_train_full", exc)
        raise
