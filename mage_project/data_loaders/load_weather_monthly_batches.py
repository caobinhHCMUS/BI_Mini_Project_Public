"""Split weather_train.csv into monthly CSV batches without loading it all into RAM."""

import glob
import os

import pandas as pd
if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import (
    fail_payload,
    payload_with_context,
    update_run_metrics,
    update_source_files,
)


@data_loader
def load_weather_monthly_batches(etl_context, *args, **kwargs):
    try:
        source_path = kwargs.get(
            "source_path",
            os.getenv("WEATHER_FILE", "/home/src/data/landing/weather_train.csv"),
        )
        batch_dir = kwargs.get(
            "batch_dir", os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches")
        )
        chunk_size = int(
            kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000"))
        )
        required = [
            "site_id",
            "timestamp",
            "air_temperature",
            "cloud_coverage",
            "dew_temperature",
            "precip_depth_1_hr",
            "sea_level_pressure",
            "wind_direction",
            "wind_speed",
        ]
        os.makedirs(batch_dir, exist_ok=True)

        for old_file in glob.glob(os.path.join(batch_dir, "weather_*.csv")):
            os.remove(old_file)

        total_rows = 0
        for chunk in pd.read_csv(source_path, chunksize=chunk_size):
            missing = sorted(set(required) - set(chunk.columns))
            if missing:
                raise ValueError(f"Thiếu cột trong weather_train.csv: {missing}")

            chunk = chunk[required].copy()
            chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="raise")
            chunk["site_id"] = pd.to_numeric(chunk["site_id"], errors="raise").astype("int64")
            numeric_columns = [
                column for column in required if column not in {"site_id", "timestamp"}
            ]
            for column in numeric_columns:
                chunk[column] = pd.to_numeric(chunk[column], errors="coerce")
            chunk["_month"] = chunk["timestamp"].dt.strftime("%Y-%m")

            for month, month_df in chunk.groupby("_month", sort=True):
                month_df = month_df.drop(columns=["_month"])
                out_path = os.path.join(batch_dir, f"weather_{month}.csv")
                exists = os.path.exists(out_path)
                month_df.to_csv(
                    out_path,
                    mode="a" if exists else "w",
                    header=not exists,
                    index=False,
                )
                total_rows += len(month_df)

        batch_files = sorted(glob.glob(os.path.join(batch_dir, "weather_*.csv")))
        if not batch_files:
            raise ValueError("Không tạo được batch tháng nào từ weather_train.csv")
        update_source_files(etl_context["run_id"], source_path)
        update_run_metrics(etl_context["run_id"], source_rows=total_rows)
        print(
            f"Đã chia weather_train.csv thành {len(batch_files)} batch tháng; {total_rows} dòng."
        )
        return payload_with_context(
            {"context": etl_context},
            batch_list=pd.DataFrame({"batch_file": batch_files}),
        )
    except Exception as exc:
        fail_payload(etl_context, "load_weather_monthly_batches", exc)
        raise
