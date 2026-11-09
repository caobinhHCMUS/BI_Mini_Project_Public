if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import begin_run


@data_loader
def init_building_extraction(*args, **kwargs):
    context = begin_run(
        pipeline_name="building_incremental",
        load_type="incremental",
        cet_override=kwargs.get("cet_override"),
    )
    print(f"[RUNNING] {context}")
    return context
