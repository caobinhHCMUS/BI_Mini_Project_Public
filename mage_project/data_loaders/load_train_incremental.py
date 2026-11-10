"""Extract only new or changed rows from the train.csv source snapshot."""

import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import fail_payload, payload_with_context, update_run_metrics, update_source_files
from utils.snapshot import select_new_or_changed


TRAIN_COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]
TRAIN_KEY_COLUMNS = ["building_id", "meter", "timestamp"]


def _is_row_quoted_csv(source_path: str) -> bool:
    """Detect files whose complete CSV record was incorrectly quoted."""
    with open(source_path, "r", encoding="utf-8-sig") as source_file:
        header = source_file.readline().strip()
    expected_header = ",".join(TRAIN_COLUMNS)
    return header == f'"{expected_header}"'


def _read_train_chunks(source_path: str, chunk_size: int):
    """Read train.csv in pandas batches, including row-quoted source files."""
    row_quoted = _is_row_quoted_csv(source_path)
    if row_quoted:
        # The source has records such as "0,0,2016-01-01 00:00:00,0.0".
        # Disable CSV quote parsing, then strip only the boundary quotes.
        reader = pd.read_csv(
            source_path,
            header=None,
            skiprows=1,
            names=TRAIN_COLUMNS,
            quotechar="\0",
            dtype="string",
            chunksize=chunk_size,
            encoding="utf-8-sig",
        )
    else:
        reader = pd.read_csv(
            source_path,
            chunksize=chunk_size,
            encoding="utf-8-sig",
        )
    for batch in reader:
        if row_quoted:
            for column in TRAIN_COLUMNS:
                batch[column] = batch[column].str.strip('"')
        yield batch


@data_loader
def load_train_incremental(etl_context, *args, **kwargs):
    """Scan the source snapshot and materialize its delta in chunk files."""
    try:
        source_path = kwargs.get(
            "source_path", os.getenv("TRAIN_FILE", "/home/src/data/landing/train.csv")
        )
        batch_dir = kwargs.get(
            "batch_dir", os.getenv("TRAIN_BATCH_DIR", "/home/src/data/train_batches")
        )
        chunk_size = int(kwargs.get("chunk_size", os.getenv("TRAIN_CHUNK_SIZE", "500000")))
        run_dir = os.path.join(batch_dir, etl_context["run_id"])
        os.makedirs(run_dir, exist_ok=True)

        batch_files = []
        source_rows = 0
        selected_rows = 0
        for sequence, chunk in enumerate(
            _read_train_chunks(source_path, chunk_size), start=1
        ):
            missing = sorted(set(TRAIN_COLUMNS) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột trong train.csv: {missing}")
            chunk = chunk[TRAIN_COLUMNS].copy()
            chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
            chunk["building_id"] = pd.to_numeric(chunk["building_id"], errors="coerce")
            chunk["meter"] = pd.to_numeric(chunk["meter"], errors="coerce")
            chunk["meter_reading"] = pd.to_numeric(chunk["meter_reading"], errors="coerce")
            source_rows += len(chunk)

            delta, _ = select_new_or_changed(
                chunk, "train", TRAIN_KEY_COLUMNS, TRAIN_COLUMNS
            )
            if delta.empty:
                continue
            output_path = os.path.join(run_dir, f"train_delta_{sequence:05d}.csv")
            delta.to_csv(output_path, index=False)
            batch_files.append(output_path)
            selected_rows += len(delta)

        update_source_files(etl_context["run_id"], source_path)
        update_run_metrics(
            etl_context["run_id"], source_rows=source_rows, selected_rows=selected_rows
        )
        print(f"[TRAIN SNAPSHOT] source={source_rows}, delta={selected_rows}")
        return payload_with_context(
            {"context": etl_context},
            batch_list=pd.DataFrame({"batch_file": batch_files}),
        )
    except Exception as exc:
        fail_payload(etl_context, "load_train_incremental", exc)
        raise
