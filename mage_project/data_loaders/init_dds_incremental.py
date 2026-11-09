if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader


@data_loader
def init_dds_incremental(*args, **kwargs):
    return {"full_refresh": False}
