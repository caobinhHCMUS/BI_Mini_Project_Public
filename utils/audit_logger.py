import os
import sys
from datetime import datetime

import pandas as pd


def get_io_config_path() -> str:
    # Attempt to locate io_config from Mage project path or current directory
    try:
        from mage_ai.data_preparation.repo_manager import get_repo_path

        return os.path.join(get_repo_path(), 'io_config.yaml')
    except Exception:
        cwd = os.getcwd()
        direct_path = os.path.join(cwd, 'io_config.yaml')
        if os.path.exists(direct_path):
            return direct_path
        parent_path = os.path.join(os.path.dirname(cwd), 'io_config.yaml')
        return parent_path if os.path.exists(parent_path) else direct_path


def log_execution(
    pipeline_name: str,
    block_name: str,
    status: str,
    records_count: int = 0,
    duration_sec: float = 0.0,
    error_msg: str = None,
    profile: str = 'dev'
) -> bool:
    """
    Logs pipeline or block run metrics to staging.stg_audit_log.
    """
    config_path = get_io_config_path()

    log_entry = {
        'pipeline_name': pipeline_name,
        'block_name': block_name,
        'execution_status': status.upper(),
        'records_processed': int(records_count),
        'execution_duration_sec': round(float(duration_sec), 2),
        'error_message': str(error_msg) if error_msg else None,
        'created_at': datetime.utcnow()
    }

    df_log = pd.DataFrame([log_entry])

    # Check for Mage MSSQL exporter availability
    try:
        from mage_ai.io.config import ConfigFileLoader
        from mage_ai.io.mssql import MSSQL

        if os.path.exists(config_path):
            with MSSQL.with_config(ConfigFileLoader(config_path, profile)) as loader:
                loader.export(
                    df_log,
                    schema_name='staging',
                    table_name='stg_audit_log',
                    if_exists='append',
                    index=False
                )
            print(f"[AUDIT LOGGED] {status} | Pipeline: {pipeline_name} | Block: {block_name} | Rows: {records_count}")
            return True
        else:
            print(f"[AUDIT STUB] io_config.yaml not found at '{config_path}'. Entry logged locally:")
            print(df_log.to_dict(orient='records')[0])
            return False

    except Exception as ex:
        print(f"[AUDIT LOCAL FALLBACK] Unable to export to remote MSSQL ({ex}). Local record:")
        print(df_log.to_dict(orient='records')[0])
        return False
