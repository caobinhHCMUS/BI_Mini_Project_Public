USE bi_warehouse;
GO

-- 1. Kiểm tra sáu dimension và hai fact đã được dbt tạo.
-- Kết quả mong đợi: mỗi bảng trả về một dòng; row_count >= 0.
SELECT 'dds.dim_date' AS object_name, COUNT(*) AS row_count FROM dds.dim_date
UNION ALL SELECT 'dds.dim_hour', COUNT(*) FROM dds.dim_hour
UNION ALL SELECT 'dds.dim_site', COUNT(*) FROM dds.dim_site
UNION ALL SELECT 'dds.dim_meter', COUNT(*) FROM dds.dim_meter
UNION ALL SELECT 'dds.dim_temperature_band', COUNT(*) FROM dds.dim_temperature_band
UNION ALL SELECT 'dds.dim_building', COUNT(*) FROM dds.dim_building
UNION ALL SELECT 'dds.fact_energy_hourly', COUNT(*) FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*) FROM dds.fact_weather_hourly;
GO

-- 2. Kiểm tra grain FactEnergyHourly.
-- Kết quả mong đợi: không trả về dòng nào.
USE bi_warehouse;
GO
SELECT energy_business_key, COUNT(*) AS occurrences
FROM dds.fact_energy_hourly
GROUP BY energy_business_key
HAVING COUNT(*) > 1;
GO

-- 3. Kiểm tra grain FactWeatherHourly.
-- Kết quả mong đợi: không trả về dòng nào.
USE bi_warehouse;
GO
SELECT weather_business_key, COUNT(*) AS occurrences
FROM dds.fact_weather_hourly
GROUP BY weather_business_key
HAVING COUNT(*) > 1;
GO

-- 4. Kiểm tra các khóa dimension của FactEnergyHourly.
-- Kết quả mong đợi: orphan_rows = 0.
SELECT COUNT(*) AS orphan_rows
FROM dds.fact_energy_hourly f
LEFT JOIN dds.dim_building b ON f.building_key = b.building_key
LEFT JOIN dds.dim_site s ON f.site_key = s.site_key
LEFT JOIN dds.dim_meter m ON f.meter_key = m.meter_key
LEFT JOIN dds.dim_temperature_band t ON f.temp_band_key = t.temp_band_key
WHERE b.building_key IS NULL OR s.site_key IS NULL
   OR m.meter_key IS NULL OR t.temp_band_key IS NULL;
GO

-- 5. Kiểm tra metric của hai fact.
-- Kết quả mong đợi: energy rows có reading_count = 1; weather rows có weather_observation_count = 1.
SELECT
    SUM(CASE WHEN reading_count <> 1 THEN 1 ELSE 0 END) AS invalid_energy_count,
    SUM(CASE WHEN zero_reading_flag NOT IN (0, 1) THEN 1 ELSE 0 END) AS invalid_zero_flag
FROM dds.fact_energy_hourly;

SELECT SUM(CASE WHEN weather_observation_count <> 1 THEN 1 ELSE 0 END) AS invalid_weather_count
FROM dds.fact_weather_hourly;
GO

-- 6. Kiểm tra quarantine dữ liệu lỗi.
-- Kết quả mong đợi: mỗi bảng có thể bằng 0; nếu > 0 thì error_code xác định rule bị vi phạm.
SELECT 'dq.reject_building' AS object_name, rule_id, error_code, reject_reason, COUNT(*) AS rejected_rows
FROM dq.reject_building GROUP BY rule_id, error_code, reject_reason
UNION ALL
SELECT 'dq.reject_train', rule_id, error_code, reject_reason, COUNT(*) FROM dq.reject_train GROUP BY rule_id, error_code, reject_reason
UNION ALL
SELECT 'dq.reject_weather', rule_id, error_code, reject_reason, COUNT(*) FROM dq.reject_weather GROUP BY rule_id, error_code, reject_reason;
GO


SELECT COUNT(*) AS energy_rows
FROM dds.fact_energy_hourly;

SELECT COUNT(*) AS weather_rows
FROM dds.fact_weather_hourly;

-- 7. Kiểm tra audit của lần chạy DDS mới nhất.
-- Kết quả mong đợi: có một dòng PIPELINE SUCCESS và 11 dòng MODEL SUCCESS;
-- không có dw_stage.stg_* hoặc dw_int.int_energy_enriched trong model_name.
SELECT
    audit_level,
    pipeline_name,
    model_name,
    target_schema,
    target_object,
    materialization,
    status,
    loaded_rows,
    inserted_rows,
    updated_rows,
    rejected_rows,
    rejected_row_rules,
    started_at,
    finished_at
FROM dds.dds_audit_log
WHERE run_id = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE'
    ORDER BY started_at DESC
)
ORDER BY CASE WHEN audit_level = 'PIPELINE' THEN 0 ELSE 1 END, model_name;
GO

-- 8. Mỗi danh sách JSON phải có đúng số phần tử bằng rejected_rows.
-- Kết quả mong đợi: không trả về dòng nào.
SELECT audit.audit_level, audit.model_name, audit.rejected_rows
FROM dds.dds_audit_log AS audit
WHERE audit.run_id = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE'
    ORDER BY started_at DESC
)
AND audit.rejected_rows <> (SELECT COUNT_BIG(*) FROM OPENJSON(audit.rejected_row_rules));
GO
