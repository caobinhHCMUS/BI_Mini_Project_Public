"""SQL Server connection and ETL logging helpers used by Mage blocks."""

import os
from datetime import datetime, timezone

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def utc_now_naive():
    return datetime.now(timezone.utc).replace(tzinfo=None)


def get_engine():
    url = URL.create(
        drivername="mssql+pymssql",
        username=os.environ["SQLSERVER_USER"],
        password=os.environ["SQLSERVER_PASSWORD"],
        host=os.environ["SQLSERVER_HOST"],
        port=int(os.getenv("SQLSERVER_PORT", "1433")),
        database=os.environ["SQLSERVER_DATABASE"],
    )
    return create_engine(url, pool_pre_ping=True, future=True)


def mark_failed(run_id, block_name, error, rejected_rows=None):
    if not run_id:
        return

    values = {
        "run_id": run_id,
        "failed_block": block_name,
        "error_message": str(error)[:4000],
        "finished_at": utc_now_naive(),
    }
    rejected_sql = ""
    if rejected_rows is not None:
        values["rejected_rows"] = int(rejected_rows)
        rejected_sql = ", rejected_rows = :rejected_rows"

    with get_engine().begin() as conn:
        conn.execute(
            text(
                f"""
                UPDATE control.etl_run_log
                SET status = 'FAILED',
                    failed_block = :failed_block,
                    error_message = :error_message,
                    finished_at = :finished_at
                    {rejected_sql}
                WHERE run_id = :run_id
                """
            ),
            values,
        )
        conn.execute(
            text(
                """
                UPDATE stage.stg_audit_log
                SET status = 'FAILED',
                    finished_at = :finished_at,
                    error_message = :error_message,
                    updated_at = :finished_at
                WHERE run_id = :run_id
                """
            ),
            values,
        )
