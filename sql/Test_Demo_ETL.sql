/*
    Kiem thu du lieu demo theo kich ban trong Demo_script.md.
    Chay tung phan sau khi pipeline tuong ung tren giao dien MageAI da DONE.
*/

USE bi_warehouse;
GO

/* ============================================================================
   PHAN 1 - KIEM THU SOURCE -> STAGE: FULL LOAD
   Muc dich: xac nhan 3 pipeline full load nap 10 dong/bang va khong update.
   ============================================================================ */

-- Test 1.1: Kiem tra audit cua building_full_load, train_full_load, weather_full_load.
SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id)
    FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_full_load', 'train_full_load', 'weather_full_load')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;
-- Ket qua mong doi: 3 dong SUCCESS; loaded_rows = inserted_rows = 10; updated_rows = 0.

-- Test 1.2: Kiem tra tong so dong cua 3 bang Stage sau full load.
SELECT 'stage.stg_building' AS table_name, COUNT(*) AS row_count FROM stage.stg_building
UNION ALL SELECT 'stage.stg_train', COUNT(*) FROM stage.stg_train
UNION ALL SELECT 'stage.stg_weather', COUNT(*) FROM stage.stg_weather;
-- Ket qua mong doi: moi bang co 10 dong.
GO

/* ============================================================================
   PHAN 2 - KIEM THU STAGE -> DDS: FULL REFRESH
   Muc dich: xac nhan fact, quarantine/reject va audit cua dds_full_refresh.
   ============================================================================ */

-- Test 2.1: Kiem tra so dong fact hop le va cac dong bi loai o DDS.
SELECT 'dds.fact_energy_hourly' AS object_name, COUNT(*) AS actual_rows FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*) FROM dds.fact_weather_hourly
UNION ALL SELECT 'dq.reject_building', COUNT(*) FROM dq.reject_building
UNION ALL SELECT 'dq.reject_train', COUNT(*) FROM dq.reject_train
UNION ALL SELECT 'dq.reject_weather', COUNT(*) FROM dq.reject_weather;
-- Ket qua mong doi: hai fact co 9 dong; moi bang dq.reject_* co 1 dong.

-- Test 2.2: Kiem tra audit tong va audit theo model cua dds_full_refresh.
SELECT audit_level, model_name, target_schema, target_object,
       status, loaded_rows, inserted_rows, updated_rows
FROM dds.dds_audit_log
WHERE run_id = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE' AND pipeline_name = 'dds_full_refresh'
    ORDER BY started_at DESC
)
ORDER BY CASE audit_level WHEN 'PIPELINE' THEN 0 ELSE 1 END, model_name;
-- Ket qua mong doi: 1 dong PIPELINE va 11 dong MODEL deu SUCCESS.
-- Dong PIPELINE: loaded_rows = inserted_rows = 21, updated_rows = 0.
GO

/* ============================================================================
   PHAN 3 - KIEM THU SOURCE -> STAGE: INCREMENTAL LOAD
   Chi chay sau khi da sua/them cac dong trong 3 file *_demo.csv theo Demo_script.md.
   Muc dich: xac nhan moi nguon co 1 insert va 1 update.
   ============================================================================ */
    -- Test 3.0: Kiem tra tong so dong cua 3 bang Stage sau incremental load.
    SELECT 'stage.stg_building' AS table_name, COUNT(*) AS row_count FROM stage.stg_building
    UNION ALL SELECT 'stage.stg_train', COUNT(*) FROM stage.stg_train
    UNION ALL SELECT 'stage.stg_weather', COUNT(*) FROM stage.stg_weather;

-- Test 3.1: Kiem tra audit cua 3 pipeline incremental o Stage.
SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id)
    FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_incremental', 'train_incremental', 'weather_incremental')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;
-- Ket qua mong doi: 3 dong SUCCESS; loaded_rows = 2; inserted_rows = 1; updated_rows = 1.

-- Test 3.2: Kiem tra ban ghi building duoc update (id 0) va insert (id 10).
SELECT building_id, primary_use, square_feet
FROM stage.stg_building
WHERE building_id IN (0, 10);
-- Ket qua mong doi: id 0 co "Education Updated", 12000; id 10 co "Retail", 35000.

-- Test 3.3: Kiem tra ban ghi train duoc update va insert theo khoa nghiep vu.
SELECT building_id, meter, [timestamp], meter_reading
FROM stage.stg_train
WHERE (building_id = 0 AND meter = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (building_id = 1 AND meter = 0 AND [timestamp] = '2016-01-01 02:00:00');
-- Ket qua mong doi: meter_reading lan luot la 125.0 va 33.0.

-- Test 3.4: Kiem tra ban ghi weather duoc update va insert theo khoa nghiep vu.
SELECT site_id, [timestamp], air_temperature
FROM stage.stg_weather
WHERE (site_id = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (site_id = 1 AND [timestamp] = '2016-01-01 02:00:00');
-- Ket qua mong doi: air_temperature lan luot la 21.0 va 19.0.
GO

/* ============================================================================
   PHAN 4 - KIEM THU STAGE -> DDS: INCREMENTAL LOAD
   Muc dich: xac nhan fact/reject va audit insert-update cua dds_incremental.
   ============================================================================ */

-- Test 4.1: Kiem tra so dong cua fact va reject sau dds_incremental.
SELECT 'dds.fact_energy_hourly' AS object_name, COUNT(*) AS actual_rows FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*) FROM dds.fact_weather_hourly
UNION ALL SELECT 'dq.reject_building', COUNT(*) FROM dq.reject_building
UNION ALL SELECT 'dq.reject_train', COUNT(*) FROM dq.reject_train
UNION ALL SELECT 'dq.reject_weather', COUNT(*) FROM dq.reject_weather;
-- Ket qua mong doi: hai fact co 10 dong; moi bang dq.reject_* van co 1 dong.



-- Test 4.4: Kiem tra 4 model trung gian khong nam trong pham vi audit DDS.
SELECT model_name AS unexpected_audit_model
FROM dds.dds_audit_log
WHERE model_name IN ('stg_building', 'stg_train', 'stg_weather', 'int_energy_enriched');
-- Ket qua mong doi: khong tra ve dong nao.
GO
