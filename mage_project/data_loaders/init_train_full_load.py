if "data_loader" not in globals():
    from mage_ai.data_preparation.decorators import data_loader

from utils.etl import begin_run


@data_loader
def init_train_full_load(*args, **kwargs):
    return begin_run("train_full_load", "full", kwargs.get("cet_override"))
