import os
import sys

import pandas as pd

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from utils.audit_logger import log_execution
from tests.data_quality_tests import (
    validate_building_metadata,
    validate_energy_batch,
    validate_weather_batch,
)

DATA_DIR = "ashrae-energy-prediction"


def run_smoke_test():
    print("=== Step 1: Validating Building Metadata ===")
    bldg_path = os.path.join(DATA_DIR, "building_metadata.csv")
    if os.path.exists(bldg_path):
        df_bldg = pd.read_csv(bldg_path, nrows=500)
    else:
        print("[WARN] Local building CSV not found. Testing with synthetic data.")
        df_bldg = pd.DataFrame({"building_id": [1, 2, 3], "square_feet": [1200, 3500, 8000]})

    validate_building_metadata(df_bldg)
    print("✓ Building metadata validation passed.")

    print("\n=== Step 2: Validating Energy Batch Sample ===")
    energy_path = os.path.join(DATA_DIR, "train.csv")
    if os.path.exists(energy_path):
        df_energy = pd.read_csv(energy_path, nrows=1000)
    else:
        print("[WARN] Local energy CSV not found. Testing with synthetic data.")
        df_energy = pd.DataFrame({"building_id": [1, 2], "meter": [0, 1], "meter_reading": [10.5, 0.0]})

    validate_energy_batch(df_energy)
    print("✓ Energy batch validation passed.")

    print("\n=== Step 3: Validating Weather Batch Sample ===")
    weather_path = os.path.join(DATA_DIR, "weather_train.csv")
    if os.path.exists(weather_path):
        df_weather = pd.read_csv(weather_path, nrows=1000)
    else:
        print("[WARN] Local weather CSV not found. Testing with synthetic data.")
        df_weather = pd.DataFrame({"site_id": [0, 0], "air_temperature": [25.0, 26.5], "precip_depth_1_hr": [0.0, -1.0]})

    validate_weather_batch(df_weather)
    print("✓ Weather batch validation passed.")

    print("\n=== Step 4: Testing Audit Log Dispatch ===")
    success = log_execution(
        pipeline_name="smoke_test_pipeline",
        block_name="sample_verification_block",
        status="SUCCESS",
        records_count=len(df_bldg),
        duration_sec=0.25,
        error_msg=None,
        profile="dev"
    )

    print("✓ Smoke test execution completed.")


if __name__ == "__main__":
    run_smoke_test()
