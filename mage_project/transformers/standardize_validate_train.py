"""Validate train deltas and keep fingerprints of rows eligible for loading."""

import os

import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer
if "test" not in globals():
    from mage_ai.data_preparation.decorators import test

from utils.etl import fail_payload, payload_with_context, update_run_metrics
from utils.snapshot import fingerprint_rows, write_state_file


TRAIN_COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]
TRAIN_KEY_COLUMNS = ["building_id", "meter", "timestamp"]


@transformer
def standardize_validate_train(payload, *args, **kwargs):
    try:
        context = payload["context"]
        files = payload["batch_list"].get("batch_file", pd.Series(dtype=str)).tolist()
        chunk_size = int(kwargs.get("chunk_size", os.getenv("TRAIN_CHUNK_SIZE", "500000")))
        base_dir = os.getenv("TRAIN_BATCH_DIR", "/home/src/data/train_batches")
        validated_dir = os.path.join(base_dir, "_validated", context["run_id"])
        state_dir = os.path.join(base_dir, "_state", context["run_id"])
        os.makedirs(validated_dir, exist_ok=True)
        valid_files, state_files = [], []
        checked = rejected = null_ids = bad_readings = sequence = 0

        for batch_file in files:
            for chunk in pd.read_csv(batch_file, chunksize=chunk_size):
                missing = sorted(set(TRAIN_COLUMNS) - set(chunk.columns))
                if missing:
                    raise ValueError(f"Thiếu cột Train: {missing}")
                chunk = chunk[TRAIN_COLUMNS].copy()
                chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
                for column in ["building_id", "meter", "meter_reading"]:
                    chunk[column] = pd.to_numeric(chunk[column], errors="coerce")
                checked += len(chunk)
                null_ids += int(chunk["building_id"].isna().sum())
                bad_reading = chunk["meter_reading"].isna() | (chunk["meter_reading"] < 0)
                bad_readings += int(bad_reading.sum())
                accepted = (
                    chunk["timestamp"].notna() & chunk["building_id"].notna()
                    & chunk["meter"].notna() & (chunk["building_id"] >= 0)
                    & (chunk["meter"] >= 0) & ~bad_reading
                )
                rejected += int((~accepted).sum())
                clean = chunk.loc[accepted].copy().drop_duplicates(TRAIN_KEY_COLUMNS, keep="last")
                if clean.empty:
                    continue
                clean[["building_id", "meter"]] = clean[["building_id", "meter"]].astype("int64")
                sequence += 1
                output = os.path.join(validated_dir, f"train_validated_{sequence:05d}.csv")
                clean.to_csv(output, index=False)
                valid_files.append(output)
                state = fingerprint_rows(clean, "train", TRAIN_KEY_COLUMNS, TRAIN_COLUMNS)
                state_files.append(write_state_file(state, state_dir, "train", sequence))

        update_run_metrics(context["run_id"], rejected_rows=rejected)
        return payload_with_context(
            payload,
            batch_list=pd.DataFrame({"batch_file": valid_files}),
            state_files=state_files,
            quality={"checked_rows": checked, "rejected_rows": rejected,
                     "null_building_id_rows": null_ids, "invalid_meter_reading_rows": bad_readings},
        )
    except Exception as exc:
        fail_payload(payload, "standardize_validate_train", exc)
        raise


@test
def test_train_data_quality(output, *args):
    quality = output["quality"]
    assert quality["checked_rows"] >= quality["rejected_rows"] >= 0
