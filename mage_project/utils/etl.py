"""Shared run-control helpers for the ASHRAE Mage pipelines."""

import json
import os
import uuid
from typing import Any

import pandas as pd
from sqlalchemy import text

from utils.sqlserver import get_engine, mark_failed, utc_now_naive
from utils.snapshot import persist_source_state


def context_from(value: Any) -> dict:
    """Return the ETL context from a block payload or a context itself."""
    if isinstance(value, dict) and "context" in value:
        return value["context"]
    if isinstance(value, dict) and "run_id" in value:
        return value
    raise TypeError("Block payload không chứa ETL context")


def payload_with_context(value: Any, **updates: Any) -> dict:
    """Build a standard payload shared by downstream Mage blocks."""
    if not isinstance(value, dict) or "context" not in value:
        raise TypeError("Block payload phải là dict có khóa context")
    payload = dict(value)
    payload.update(updates)
    return payload


def _parse_cet(raw_value: Any) -> Any:
    if not raw_value:
        return utc_now_naive()
    return pd.to_datetime(raw_value, utc=True).tz_convert(None).to_pydatetime()


def begin_run(
    pipeline_name: str,
    load_type: str,
    cet_override: Any = None,
) -> dict:
    """Create a RUNNING log row and return the context for downstream blocks."""
    load_type = load_type.lower()
    if load_type not in {"full", "incremental"}:
        raise ValueError("load_type chỉ nhận full hoặc incremental")

    run_id = str(uuid.uuid4())
    cet = _parse_cet(cet_override)
    with get_engine().begin() as conn:
        lset = None
        if load_type == "incremental":
            lset = conn.execute(
                text(
                    """
                    SELECT last_successful_extraction_time
                    FROM control.etl_watermark
                    WHERE pipeline_name = :pipeline_name
                    """
                ),
                {"pipeline_name": pipeline_name},
            ).scalar_one_or_none()
            if lset is None:
                lset = pd.Timestamp("1900-01-01").to_pydatetime()
            if cet < lset:
                raise ValueError(f"CET ({cet}) phải lớn hơn hoặc bằng LSET ({lset})")

        conn.execute(
            text(
                """
                INSERT INTO control.etl_run_log
                (
                    run_id, pipeline_name, load_type, status,
                    lset, cet, started_at
                )
                VALUES
                (
                    :run_id, :pipeline_name, :load_type, 'RUNNING',
                    :lset, :cet, :started_at
                )
                """
            ),
            {
                "run_id": run_id,
                "pipeline_name": pipeline_name,
                "load_type": load_type,
                "lset": lset,
                "cet": cet,
                "started_at": utc_now_naive(),
            },
        )
        conn.execute(
            text(
                """
                INSERT INTO stage.stg_audit_log
                (
                    run_id, pipeline_name, status, started_at,
                    loaded_rows, updated_at
                )
                VALUES
                (
                    :run_id, :pipeline_name, 'RUNNING', :started_at,
                    0, :started_at
                )
                """
            ),
            {
                "run_id": run_id,
                "pipeline_name": pipeline_name,
                "started_at": utc_now_naive(),
            },
        )

    context = {
        "run_id": run_id,
        "pipeline_name": pipeline_name,
        "load_type": load_type,
        "cet": cet,
    }
    if lset is not None:
        context["lset"] = lset
    return context


def update_run_metrics(run_id: str, **metrics: int) -> None:
    """Set counters on the current run log row."""
    allowed = {"source_rows", "selected_rows", "loaded_rows", "rejected_rows"}
    invalid = set(metrics) - allowed
    if invalid:
        raise ValueError(f"Metric không hợp lệ: {sorted(invalid)}")
    if not metrics:
        return

    assignments = ", ".join(f"{name} = :{name}" for name in metrics)
    values = {"run_id": run_id, **{name: int(value) for name, value in metrics.items()}}
    with get_engine().begin() as conn:
        conn.execute(
            text(
                f"""
                UPDATE control.etl_run_log
                SET {assignments}
                WHERE run_id = :run_id
                """
            ),
            values,
        )
        if "loaded_rows" in metrics:
            conn.execute(
                text(
                    """
                    UPDATE stage.stg_audit_log
                    SET loaded_rows = :loaded_rows,
                        updated_at = :updated_at
                    WHERE run_id = :run_id
                    """
                ),
                {
                    "run_id": run_id,
                    "loaded_rows": int(metrics["loaded_rows"]),
                    "updated_at": utc_now_naive(),
                },
            )


def update_source_files(run_id: str, source_files: str) -> None:
    """Record the source path(s) used by a run."""
    with get_engine().begin() as conn:
        conn.execute(
            text(
                """
                UPDATE control.etl_run_log
                SET source_files = :source_files
                WHERE run_id = :run_id
                """
            ),
            {"run_id": run_id, "source_files": source_files},
        )


def update_stage_load_metrics(
    run_id: str,
    loaded_rows: int,
    inserted_rows: int,
    updated_rows: int,
    updated_row_ids: list[int] | None = None,
) -> None:
    """Record actual stage-write actions for either full or incremental loads."""
    loaded_rows = int(loaded_rows)
    inserted_rows = int(inserted_rows)
    updated_rows = int(updated_rows)
    row_ids = sorted(int(row_id) for row_id in (updated_row_ids or []))
    if loaded_rows != inserted_rows + updated_rows:
        raise ValueError("loaded_rows phải bằng inserted_rows + updated_rows")
    if len(row_ids) != updated_rows or any(row_id < 1 for row_id in row_ids):
        raise ValueError("updated_row_ids phải chứa một ID hợp lệ cho mỗi dòng update")
    with get_engine().begin() as conn:
        conn.execute(
            text(
                """
                UPDATE control.etl_run_log
                SET loaded_rows = :loaded_rows
                WHERE run_id = :run_id
                """
            ),
            {"run_id": run_id, "loaded_rows": loaded_rows},
        )
        conn.execute(
            text(
                """
                UPDATE stage.stg_audit_log
                SET loaded_rows = :loaded_rows,
                    inserted_rows = :inserted_rows,
                    updated_rows = :updated_rows,
                    updated_row_ids = :updated_row_ids,
                    updated_at = :updated_at
                WHERE run_id = :run_id
                """
            ),
            {
                "run_id": run_id,
                "loaded_rows": loaded_rows,
                "inserted_rows": inserted_rows,
                "updated_rows": updated_rows,
                "updated_row_ids": json.dumps(row_ids, separators=(",", ":")),
                "updated_at": utc_now_naive(),
            },
        )


def finalize_success(payload: dict) -> dict:
    """Atomically mark the run SUCCESS and advance its watermark."""
    context = context_from(payload)
    run_id = context["run_id"]
    loaded_rows = int(payload.get("loaded_rows", context.get("loaded_rows", 0)))
    with get_engine().begin() as conn:
        persist_source_state(conn, payload)
        conn.execute(
            text(
                """
                UPDATE control.etl_run_log
                SET status = 'SUCCESS',
                    loaded_rows = :loaded_rows,
                    finished_at = :finished_at
                WHERE run_id = :run_id
                """
            ),
            {
                "run_id": run_id,
                "loaded_rows": loaded_rows,
                "finished_at": utc_now_naive(),
            },
        )
        conn.execute(
            text(
                """
                UPDATE stage.stg_audit_log
                SET status = 'SUCCESS',
                    loaded_rows = :loaded_rows,
                    finished_at = :finished_at,
                    error_message = NULL,
                    updated_at = :finished_at
                WHERE run_id = :run_id
                """
            ),
            {
                "run_id": run_id,
                "loaded_rows": loaded_rows,
                "finished_at": utc_now_naive(),
            },
        )
        if context["load_type"] == "incremental":
            updated = conn.execute(
                text(
                    """
                    UPDATE control.etl_watermark
                    SET last_successful_extraction_time = :cet,
                        updated_at = :updated_at
                    WHERE pipeline_name = :pipeline_name
                    """
                ),
                {
                    "pipeline_name": context["pipeline_name"],
                    "cet": context["cet"],
                    "updated_at": utc_now_naive(),
                },
            ).rowcount
            if not updated:
                conn.execute(
                    text(
                        """
                        INSERT INTO control.etl_watermark
                        (
                            pipeline_name,
                            last_successful_extraction_time,
                            updated_at
                        )
                        VALUES (:pipeline_name, :cet, :updated_at)
                        """
                    ),
                    {
                        "pipeline_name": context["pipeline_name"],
                        "cet": context["cet"],
                        "updated_at": utc_now_naive(),
                    },
                )

    return payload_with_context(payload, status="SUCCESS")


def fail_payload(value: Any, block_name: str, error: Exception) -> None:
    """Best-effort failure logging for a block exception."""
    try:
        context = context_from(value)
        mark_failed(context["run_id"], block_name, error)
    except Exception:
        # Preserve the original block exception if the control database is down.
        pass
