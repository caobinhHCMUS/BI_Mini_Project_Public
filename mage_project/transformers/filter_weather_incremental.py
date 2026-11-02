import os

import pandas as pd
if "transformer" not in globals():
    from mage_ai.data_preparation.decorators import transformer

from utils.etl import fail_payload, payload_with_context, update_run_metrics


@transformer
def filter_weather_incremental(payload, *args, **kwargs):
    """Materialize only rows in the half-open incremental window (LSET, CET]."""
    try:
        context = payload["context"]
        batch_list = payload["batch_list"]
        chunk_size = int(kwargs.get("chunk_size", os.getenv("WEATHER_CHUNK_SIZE", "250000")))
        selected_dir = os.path.join(
            os.getenv("WEATHER_BATCH_DIR", "/home/src/data/weather_batches"),
            "_selected",
            context["run_id"],
        )
        os.makedirs(selected_dir, exist_ok=True)
        selected_files = []
        selected_rows = 0
        lset = pd.Timestamp(context["lset"])
        cet = pd.Timestamp(context["cet"])

        for batch_file in batch_list["batch_file"].tolist():
            output_path = os.path.join(selected_dir, os.path.basename(batch_file))
            wrote_header = False
            for chunk in pd.read_csv(batch_file, chunksize=chunk_size):
                chunk["timestamp"] = pd.to_datetime(chunk["timestamp"], errors="raise")
                selected = chunk[
                    (chunk["timestamp"] > lset) & (chunk["timestamp"] <= cet)
                ]
                if selected.empty:
                    continue
                selected.to_csv(
                    output_path,
                    mode="a" if wrote_header else "w",
                    header=not wrote_header,
                    index=False,
                )
                wrote_header = True
                selected_rows += len(selected)
            if wrote_header:
                selected_files.append(output_path)

        update_run_metrics(context["run_id"], selected_rows=selected_rows)
        print(f"[FILTER WEATHER] LSET={lset}, CET={cet}, rows={selected_rows}")
        return payload_with_context(
            payload,
            batch_list=pd.DataFrame({"batch_file": selected_files}),
        )
    except Exception as exc:
        fail_payload(payload, "filter_weather_incremental", exc)
        raise
