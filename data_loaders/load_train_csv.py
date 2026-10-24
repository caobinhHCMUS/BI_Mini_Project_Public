import pandas as pd
if 'data_loader' not in globals():
    from mage_ai.data_preparation.decorators import data_loader

@data_loader
def load_data_from_file(*args, **kwargs):
    # Đổi đường dẫn theo file tương ứng với máy tính của người chạy
    filepath = '/home/src/ashrae_dwh/building_metadata.csv' 
    
    return pd.read_csv(filepath)