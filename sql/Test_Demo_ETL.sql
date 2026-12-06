USE bi_warehouse;
GO

-- 1. Full load Stage: mỗi pipeline nạp đủ 10 dòng và không có update.
SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows, updated_row_ids
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id) FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_full_load', 'train_full_load', 'weather_full_load')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;
GO

-- 2. Audit DDS full refresh: 1 dòng PIPELINE và 11 dòng MODEL đều SUCCESS.
DECLARE @latest_dds_full_run UNIQUEIDENTIFIER = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE' AND pipeline_name = 'dds_full_refresh'
    ORDER BY started_at DESC
);

SELECT audit_level, model_name, target_schema, target_object, status,
       loaded_rows, inserted_rows, updated_rows
FROM dds.dds_audit_log
WHERE run_id = @latest_dds_full_run
ORDER BY CASE WHEN audit_level = 'PIPELINE' THEN 0 ELSE 1 END, model_name;
-- Kết quả mong đợi: 12 dòng; PIPELINE có loaded_rows = inserted_rows = 21,
-- 11 MODEL gồm 6 dimension view, 3 reject table và 2 fact table.
GO

-- 3. Số dòng Stage theo phase hiện tại: 10 sau baseline, 11 sau delta.
-- Nhờ vậy có thể chạy lại toàn bộ file này sau delta mà không cho kết quả gây nhầm lẫn.
DECLARE @expected_stage_rows INT = CASE
    WHEN (
        SELECT COUNT(*)
        FROM stage.stg_audit_log
        WHERE pipeline_name IN ('building_incremental', 'train_incremental', 'weather_incremental')
          AND status = 'SUCCESS'
    ) = 3 THEN 11
    ELSE 10
END;

SELECT 'stage.stg_building' AS object_name, COUNT(*) AS actual_rows, @expected_stage_rows AS expected_rows FROM stage.stg_building
UNION ALL SELECT 'stage.stg_train', COUNT(*), @expected_stage_rows FROM stage.stg_train
UNION ALL SELECT 'stage.stg_weather', COUNT(*), @expected_stage_rows FROM stage.stg_weather;
GO

-- 4. Incremental Stage với data/incremental_run2: building có 1 insert và 4 update;
-- train và weather mỗi nguồn có 1 insert và 1 update.
SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows, updated_row_ids
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id) FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_incremental', 'train_incremental', 'weather_incremental')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;
GO

-- 5. Xác nhận giá trị update và dòng mới ở Stage.
SELECT row_id, building_id, primary_use, square_feet FROM stage.stg_building WHERE building_id IN (0, 1, 3, 5, 10);
SELECT row_id, building_id, meter, [timestamp], meter_reading FROM stage.stg_train
WHERE (building_id = 0 AND meter = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (building_id = 1 AND meter = 0 AND [timestamp] = '2016-01-01 02:00:00');
SELECT row_id, site_id, [timestamp], air_temperature FROM stage.stg_weather
WHERE (site_id = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (site_id = 1 AND [timestamp] = '2016-01-01 02:00:00');
GO

-- 6. DDS: mỗi bảng reject có đúng một dòng; hai fact có 10 dòng hợp lệ sau delta.
SELECT 'dq.reject_building' AS object_name, COUNT(*) AS actual_rows, 1 AS expected_rows FROM dq.reject_building
UNION ALL SELECT 'dq.reject_train', COUNT(*), 1 FROM dq.reject_train
UNION ALL SELECT 'dq.reject_weather', COUNT(*), 1 FROM dq.reject_weather
UNION ALL SELECT 'dds.fact_energy_hourly', COUNT(*), 10 FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*), 10 FROM dds.fact_weather_hourly;
GO

-- 7. DDS incremental audit: 1 dòng PIPELINE + 11 dòng MODEL;
-- Fact có tổng 2 insert, 2 update; reject có tổng 3 insert; view không insert/update.
DECLARE @latest_dds_run UNIQUEIDENTIFIER = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE' AND pipeline_name = 'dds_incremental'
    ORDER BY started_at DESC
);

SELECT audit_level, model_name, target_schema, target_object, materialization,
       status, loaded_rows, inserted_rows, updated_rows
FROM dds.dds_audit_log
WHERE run_id = @latest_dds_run
ORDER BY CASE WHEN audit_level = 'PIPELINE' THEN 0 ELSE 1 END, model_name;
GO

-- 8. Không được audit bốn model trung gian bị loại khỏi phạm vi.
SELECT model_name
FROM dds.dds_audit_log
WHERE model_name IN ('stg_building', 'stg_train', 'stg_weather', 'int_energy_enriched');
-- Kết quả mong đợi: không trả về dòng nào.
GO
