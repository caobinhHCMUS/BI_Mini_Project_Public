"""Audit helpers for dbt models that load data from Stage into DDS."""

from __future__ import annotations

import json
import uuid
from dataclasses import dataclass

from sqlalchemy import text

from utils.sqlserver import get_engine, utc_now_naive


@dataclass(frozen=True)
class AuditedModel:
    """A dbt output included in DDS audit logging."""

    model_name: str
    target_schema: str
    target_object: str
    materialization: str


# dw_stage.stg_* and dw_int.int_energy_enriched are intentionally excluded.
AUDITED_MODELS = (
    AuditedModel("dim_date", "dds", "dim_date", "view"),
    AuditedModel("dim_hour", "dds", "dim_hour", "view"),
    AuditedModel("site", "dds", "dim_site", "view"),
    AuditedModel("dim_meter", "dds", "dim_meter", "view"),
    AuditedModel("dim_temperature_band", "dds", "dim_temperature_band", "view"),
    AuditedModel("dim_building", "dds", "dim_building", "view"),
    AuditedModel("reject_building", "dq", "reject_building", "table"),
    AuditedModel("reject_train", "dq", "reject_train", "table"),
    AuditedModel("reject_weather", "dq", "reject_weather", "table"),
    AuditedModel("fact_energy_hourly", "dds", "fact_energy_hourly", "incremental"),
    AuditedModel("fact_weather_hourly", "dds", "fact_weather_hourly", "incremental"),
)

REJECT_IDENTIFIERS = {
    "reject_building": ("stg_building", {"building_id": "building_id_raw"}),
    "reject_train": (
        "stg_train",
        {"building_id": "building_id_raw", "meter": "meter_raw", "timestamp": "timestamp_raw"},
    ),
    "reject_weather": ("stg_weather", {"site_id": "site_id_raw", "timestamp": "timestamp_raw"}),
}


FACT_SNAPSHOT_SQL = {
    "fact_energy_hourly": """
        SELECT
            energy_business_key AS business_key,
            CONVERT(varchar(64), HASHBYTES('SHA2_256', CONCAT(
                COALESCE(CONVERT(nvarchar(max), date_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), hour_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), building_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), site_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), meter_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), temp_band_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), reading_raw), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), reading_kwh_equivalent), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), reading_count), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), zero_reading_flag), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), high_reading_flag), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), conversion_status), N'<NULL>')
            )), 2) AS row_hash
        FROM dds.fact_energy_hourly
    """,
    "fact_weather_hourly": """
        SELECT
            weather_business_key AS business_key,
            CONVERT(varchar(64), HASHBYTES('SHA2_256', CONCAT(
                COALESCE(CONVERT(nvarchar(max), date_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), hour_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), site_key), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), air_temperature_c), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), dew_temperature_c), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), sea_level_pressure), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), wind_speed), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), wind_direction), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), cloud_coverage), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), precip_depth_1_hr), N'<NULL>'), N'|',
                COALESCE(CONVERT(nvarchar(max), weather_observation_count), N'<NULL>')
            )), 2) AS row_hash
        FROM dds.fact_weather_hourly
    """,
}


def _quoted_relation(schema: str, name: str) -> str:
    return f"[{schema}].[{name}]"


def _snapshot_table_name(model_name: str, run_id: str) -> str:
    return f"dds_audit_before_{model_name}_{run_id.replace('-', '')}"


def _relation_exists(conn, schema: str, name: str) -> bool:
    return conn.execute(
        text("SELECT OBJECT_ID(:relation_name)"),
        {"relation_name": f"{schema}.{name}"},
    ).scalar_one_or_none() is not None


def _prepare_fact_snapshots(conn, run_id: str, full_refresh: bool) -> dict[str, str]:
    """Persist pre-run fact hashes for logical insert/update measurement."""
    if full_refresh:
        return {}

    snapshots: dict[str, str] = {}
    for model_name, select_sql in FACT_SNAPSHOT_SQL.items():
        table_name = _snapshot_table_name(model_name, run_id)
        relation = _quoted_relation("control", table_name)
        conn.execute(text(f"DROP TABLE IF EXISTS {relation}"))
        conn.execute(
            text(
                f"CREATE TABLE {relation} "
                "(business_key NVARCHAR(512) NOT NULL PRIMARY KEY, row_hash CHAR(64) NOT NULL)"
            )
        )
        target_object = "fact_energy_hourly" if model_name == "fact_energy_hourly" else "fact_weather_hourly"
        if _relation_exists(conn, "dds", target_object):
            conn.execute(text(f"INSERT INTO {relation} (business_key, row_hash) {select_sql}"))
        snapshots[model_name] = table_name
    return snapshots


def begin_dds_audit(pipeline_name: str, full_refresh: bool) -> dict:
    """Create the parent RUNNING audit record before dbt starts."""
    run_id = str(uuid.uuid4())
    started_at = utc_now_naive()
    with get_engine().begin() as conn:
        conn.execute(
            text(
                """
                INSERT INTO dds.dds_audit_log
                (
                    run_id, audit_level, pipeline_name, status, started_at,
                    loaded_rows, inserted_rows, updated_rows, updated_at
                )
                VALUES
                (
                    :run_id, 'PIPELINE', :pipeline_name, 'RUNNING', :started_at,
                    0, 0, 0, :started_at
                )
                """
            ),
            {"run_id": run_id, "pipeline_name": pipeline_name, "started_at": started_at},
        )
        snapshots = _prepare_fact_snapshots(conn, run_id, full_refresh)
    return {
        "run_id": run_id,
        "pipeline_name": pipeline_name,
        "full_refresh": bool(full_refresh),
        "started_at": started_at,
        "fact_snapshots": snapshots,
    }


def _count_rows(conn, model: AuditedModel) -> int:
    return int(
        conn.execute(
            text(f"SELECT COUNT_BIG(*) FROM {_quoted_relation(model.target_schema, model.target_object)}")
        ).scalar_one()
    )


def _rejected_row_details(conn, model: AuditedModel) -> list[dict]:
    """List the current rejected Stage rows with the rule that rejected each one."""
    if model.model_name not in REJECT_IDENTIFIERS:
        return []

    source_table, identifier_columns = REJECT_IDENTIFIERS[model.model_name]
    selected = ", ".join(
        f"[{raw_name}] AS [{name}]" for name, raw_name in identifier_columns.items()
    )
    order_by = ", ".join(f"[{name}]" for name in identifier_columns)
    rows = conn.execute(
        text(
            f"SELECT {selected}, [rule_id] "
            f"FROM {_quoted_relation(model.target_schema, model.target_object)} "
            f"ORDER BY {order_by}, [rule_id]"
        )
    ).mappings()
    details = []
    for row in rows:
        identifier = {
            name: (int(row[name]) if name != "timestamp" and row[name] is not None else row[name])
            for name in identifier_columns
        }
        details.append(
            {"source_table": source_table, "row_identifier": identifier, "rule_id": int(row["rule_id"])}
        )
    return details


def _details_json(details: list[dict]) -> str:
    return json.dumps(details, ensure_ascii=False, separators=(",", ":"))


def _fact_incremental_metrics(conn, model: AuditedModel, snapshot_name: str | None) -> tuple[int, int, int]:
    """Return logical loaded, inserted and updated rows for an incremental fact."""
    if not snapshot_name:
        rows = _count_rows(conn, model)
        return rows, rows, 0

    snapshot_relation = _quoted_relation("control", snapshot_name)
    current_sql = FACT_SNAPSHOT_SQL[model.model_name]
    row = conn.execute(
        text(
            f"""
            WITH current_rows AS ({current_sql})
            SELECT
                COALESCE(SUM(CASE WHEN previous.business_key IS NULL THEN 1 ELSE 0 END), 0) AS inserted_rows,
                COALESCE(SUM(CASE WHEN previous.business_key IS NOT NULL
                                      AND previous.row_hash <> current_rows.row_hash
                                  THEN 1 ELSE 0 END), 0) AS updated_rows
            FROM current_rows
            LEFT JOIN {snapshot_relation} previous
              ON current_rows.business_key = previous.business_key
            """
        )
    ).one()
    inserted_rows, updated_rows = int(row.inserted_rows), int(row.updated_rows)
    return inserted_rows + updated_rows, inserted_rows, updated_rows


def _drop_fact_snapshots(conn, context: dict) -> None:
    for table_name in context.get("fact_snapshots", {}).values():
        conn.execute(text(f"DROP TABLE IF EXISTS {_quoted_relation('control', table_name)}"))


def complete_dds_audit(context: dict) -> dict:
    """Write successful model rows and complete the parent pipeline row."""
    completed_at = utc_now_naive()
    total_loaded = total_inserted = total_updated = 0
    total_rejected = 0
    pipeline_rejected_details: list[dict] = []
    model_metrics: list[dict] = []
    try:
        with get_engine().begin() as conn:
            for model in AUDITED_MODELS:
                if model.materialization == "view":
                    loaded_rows, inserted_rows, updated_rows = _count_rows(conn, model), 0, 0
                elif model.materialization == "incremental":
                    loaded_rows, inserted_rows, updated_rows = _fact_incremental_metrics(
                        conn,
                        model,
                        context.get("fact_snapshots", {}).get(model.model_name),
                    )
                else:
                    loaded_rows = _count_rows(conn, model)
                    inserted_rows, updated_rows = loaded_rows, 0

                rejected_details = _rejected_row_details(conn, model)
                rejected_rows = len(rejected_details)

                conn.execute(
                    text(
                        """
                        INSERT INTO dds.dds_audit_log
                        (
                            run_id, audit_level, pipeline_name, model_name,
                            target_schema, target_object, materialization, status,
                            started_at, finished_at, loaded_rows, inserted_rows,
                            updated_rows, rejected_rows, rejected_row_rules, updated_at
                        )
                        VALUES
                        (
                            :run_id, 'MODEL', :pipeline_name, :model_name,
                            :target_schema, :target_object, :materialization, 'SUCCESS',
                            :started_at, :finished_at, :loaded_rows, :inserted_rows,
                            :updated_rows, :rejected_rows, :rejected_row_rules, :finished_at
                        )
                        """
                    ),
                    {
                        "run_id": context["run_id"],
                        "pipeline_name": context["pipeline_name"],
                        "model_name": model.model_name,
                        "target_schema": model.target_schema,
                        "target_object": model.target_object,
                        "materialization": model.materialization,
                        "started_at": context["started_at"],
                        "finished_at": completed_at,
                        "loaded_rows": loaded_rows,
                        "inserted_rows": inserted_rows,
                        "updated_rows": updated_rows,
                        "rejected_rows": rejected_rows,
                        "rejected_row_rules": _details_json(rejected_details),
                    },
                )
                model_metrics.append(
                    {
                        "model_name": model.model_name,
                        "loaded_rows": loaded_rows,
                        "inserted_rows": inserted_rows,
                        "updated_rows": updated_rows,
                        "rejected_rows": rejected_rows,
                    }
                )
                if model.materialization != "view":
                    total_loaded += loaded_rows
                    total_inserted += inserted_rows
                    total_updated += updated_rows
                total_rejected += rejected_rows
                pipeline_rejected_details.extend(rejected_details)

            conn.execute(
                text(
                    """
                    UPDATE dds.dds_audit_log
                    SET status = 'SUCCESS', finished_at = :finished_at,
                        loaded_rows = :loaded_rows, inserted_rows = :inserted_rows,
                        updated_rows = :updated_rows, rejected_rows = :rejected_rows,
                        rejected_row_rules = :rejected_row_rules, error_message = NULL,
                        updated_at = :finished_at
                    WHERE run_id = :run_id AND audit_level = 'PIPELINE'
                    """
                ),
                {
                    "run_id": context["run_id"],
                    "finished_at": completed_at,
                    "loaded_rows": total_loaded,
                    "inserted_rows": total_inserted,
                    "updated_rows": total_updated,
                    "rejected_rows": total_rejected,
                    "rejected_row_rules": _details_json(pipeline_rejected_details),
                },
            )
            _drop_fact_snapshots(conn, context)
    except Exception:
        fail_dds_audit(context, "Không thể hoàn tất DDS audit log")
        raise

    return {
        "loaded_rows": total_loaded,
        "inserted_rows": total_inserted,
        "updated_rows": total_updated,
        "rejected_rows": total_rejected,
        "model_metrics": model_metrics,
    }


def fail_dds_audit(context: dict, error: Exception | str) -> None:
    """Mark the parent audit record failed and remove transient fact snapshots."""
    if not context or not context.get("run_id"):
        return
    finished_at = utc_now_naive()
    try:
        with get_engine().begin() as conn:
            conn.execute(
                text(
                    """
                    UPDATE dds.dds_audit_log
                    SET status = 'FAILED', finished_at = :finished_at,
                        error_message = :error_message, updated_at = :finished_at
                    WHERE run_id = :run_id AND audit_level = 'PIPELINE'
                    """
                ),
                {
                    "run_id": context["run_id"],
                    "finished_at": finished_at,
                    "error_message": str(error)[:4000],
                },
            )
            _drop_fact_snapshots(conn, context)
    except Exception:
        # Preserve the original dbt/audit exception for Mage to display.
        pass
