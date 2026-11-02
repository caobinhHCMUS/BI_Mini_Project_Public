import os

if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import begin_run


@data_loader
def init_energy_extraction(*args, **kwargs):
    context = begin_run(
        pipeline_name="energy_monthly_incremental",
        load_type="incremental",
        cet_override=kwargs.get(
            "cet_override", os.getenv("ENERGY_CET_OVERRIDE")
        ),
    )
    print(f"[RUNNING] {context}")
    return context
