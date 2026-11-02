if "data_exporter" not in globals():
    from mage_ai.data_preparation.decorators import data_exporter

from utils.etl import fail_payload, finalize_success


@data_exporter
def commit_building_success(payload, **kwargs):
    try:
        result = finalize_success(payload)
        print(f"[SUCCESS] {result['context']['pipeline_name']}")
        return result
    except Exception as exc:
        fail_payload(payload, "commit_building_success", exc)
        raise
