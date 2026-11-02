import os

import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer
if "test" not in globals():
    from mage_ai.data_preparation.decorators import test

from utils.etl import fail_payload, payload_with_context, update_run_metrics


EXPECTED_COLUMNS = ["building_id", "meter", "timestamp", "meter_reading"]


@transformer
def standardize_validate_energy(payload, *args, **kwargs):
    try:
        context = payload["context"]
        batch_list = payload["batch_list"]
        batch_files = (
            batch_list["batch_file"].tolist()
            if isinstance(batch_list, pd.DataFrame)
            and "batch_file" in batch_list.columns
            else []
        )
        chunk_size = int(kwargs.get("chunk_size", os.getenv("ENERGY_CHUNK_SIZE", "500000")))
        output_dir = os.path.join(
            os.getenv("ENERGY_BATCH_DIR", "/home/src/data/energy_batches"),
            "_validated",
            context["run_id"],
        )
        os.makedirs(output_dir, exist_ok=True)
        validated_files = []
        rejected_rows = 0
        checked_rows = 0
        null_building_id_rows = 0
        invalid_meter_reading_rows = 0

        for batch_file in batch_files:
            output_path = os.path.join(output_dir, os.path.basename(batch_file))
            wrote_header = False
            for chunk in pd.read_csv(batch_file, chunksize=chunk_size):
                missing = sorted(set(EXPECTED_COLUMNS) - set(chunk.columns))
                if missing:
                    raise ValueError(f"Thiếu cột Energy: {missing}")
                chunk = chunk[EXPECTED_COLUMNS].copy()
                chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="coerce")
                chunk["building_id"] = pd.to_numeric(
                    chunk["building_id"], errors="coerce"
                )
                chunk["meter"] = pd.to_numeric(chunk["meter"], errors="coerce")
                chunk["meter_reading"] = pd.to_numeric(
                    chunk["meter_reading"], errors="coerce"
                )
                checked_rows += len(chunk)
                null_building_id_rows += int(chunk["building_id"].isna().sum())
                invalid_meter_reading = (
                    chunk["meter_reading"].isna()
                    | (chunk["meter_reading"] < 0)
                )
                invalid_meter_reading_rows += int(invalid_meter_reading.sum())
                valid = (
                    chunk["timestamp"].notna()
                    & chunk["building_id"].notna()
                    & chunk["meter"].notna()
                    & (chunk["building_id"] >= 0)
                    & (chunk["meter"] >= 0)
                    & ~invalid_meter_reading
                )
                rejected_rows += int((~valid).sum())
                chunk = chunk.loc[valid].copy()
                if chunk.empty:
                    continue
                chunk["building_id"] = chunk["building_id"].astype("int64")
                chunk["meter"] = chunk["meter"].astype("int64")
                chunk = chunk.drop_duplicates(
                    subset=["building_id", "meter", "timestamp"], keep="last"
                )
                chunk.to_csv(
                    output_path,
                    mode="a" if wrote_header else "w",
                    header=not wrote_header,
                    index=False,
                )
                wrote_header = True
            if wrote_header:
                validated_files.append(output_path)

        update_run_metrics(context["run_id"], rejected_rows=rejected_rows)
        print(f"[VALIDATE ENERGY] rejected_rows={rejected_rows}")
        return payload_with_context(
            payload,
            batch_list=pd.DataFrame({"batch_file": validated_files}),
            quality={
                "checked_rows": checked_rows,
                "rejected_rows": rejected_rows,
                "null_building_id_rows": null_building_id_rows,
                "invalid_meter_reading_rows": invalid_meter_reading_rows,
            },
        )
    except Exception as exc:
        fail_payload(payload, "standardize_validate_energy", exc)
        raise


@test
def test_energy_data_quality(output, *args):
    """Block null keys and null/negative meter readings before SQL upsert."""
    try:
        quality = output["quality"]
        assert quality["null_building_id_rows"] == 0, (
            f"Có {quality['null_building_id_rows']} dòng building_id rỗng"
        )
        assert quality["invalid_meter_reading_rows"] == 0, (
            "meter_reading có giá trị NULL hoặc âm: "
            f"{quality['invalid_meter_reading_rows']} dòng"
        )
        assert quality["rejected_rows"] == 0, (
            f"Energy có {quality['rejected_rows']} dòng không hợp lệ"
        )
    except (AssertionError, KeyError, TypeError) as exc:
        fail_payload(output, "test_energy_data_quality", exc)
        raise
