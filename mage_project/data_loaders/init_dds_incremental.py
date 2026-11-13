if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.dds_audit import begin_dds_audit


@data_loader
def init_dds_incremental(*args, **kwargs):
    return {
        "full_refresh": False,
        "dds_audit": begin_dds_audit("dds_incremental", full_refresh=False),
    }
