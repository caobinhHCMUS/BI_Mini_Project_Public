if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter

from utils.etl import fail_payload, finalize_success


@data_exporter
def commit_building_full_success(payload, **kwargs):
    try:
        return finalize_success(payload)
    except Exception as exc:
        fail_payload(payload, "commit_building_full_success", exc)
        raise
