"""Run the standalone dbt project that loads DDS from SQL Server staging."""

import os
import subprocess

from utils.dds_audit import complete_dds_audit, fail_dds_audit


DBT_PROJECT_DIR = "/home/src/mage_project/dbt/ashrae_dw"


def run_dbt_build(full_refresh=False, audit_context=None):
    project_dir = os.getenv("DBT_PROJECT_DIR", DBT_PROJECT_DIR)
    profiles_dir = os.getenv("DBT_PROFILES_DIR", project_dir)
    command = [
        "dbt",
        "build",
        "--project-dir",
        project_dir,
        "--profiles-dir",
        profiles_dir,
    ]
    if full_refresh:
        command.append("--full-refresh")
    result = subprocess.run(command, check=False, text=True, capture_output=True)
    if result.returncode:
        error = RuntimeError(f"dbt build thất bại:\n{result.stdout}\n{result.stderr}")
        if audit_context:
            fail_dds_audit(audit_context, error)
        raise error

    audit_metrics = complete_dds_audit(audit_context) if audit_context else {}
    return {"command": " ".join(command), "stdout": result.stdout, **audit_metrics}
