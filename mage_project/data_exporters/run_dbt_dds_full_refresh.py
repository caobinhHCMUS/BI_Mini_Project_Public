if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter

from utils.dbt import run_dbt_build


@data_exporter
def run_dbt_dds_full_refresh(payload, **kwargs):
    return {
        **payload,
        **run_dbt_build(full_refresh=True, audit_context=payload["dds_audit"]),
    }
