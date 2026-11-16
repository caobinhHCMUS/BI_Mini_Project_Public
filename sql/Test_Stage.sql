-- Test script for the bi_warehouse database
-- Test 

-- Building_full_load
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows,
       (
          select count(*)
            from stage.stg_building
       ) as stage_rows
  from stage.stg_audit_log
 where pipeline_name = 'building_full_load'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows, updated_rows = 0
--stage_rows = loaded_rows.
--=> Chính xác

--Train_full_load
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows,
       (
          select count(*)
            from stage.stg_train
       ) as stage_rows
  from stage.stg_audit_log
 where pipeline_name = 'train_full_load'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows, updated_rows = 0
--sage_rows = loaded_rows.

--Weather_full_load
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows,
       (
          select count(*)
            from stage.stg_weather
       ) as stage_rows
  from stage.stg_audit_log
 where pipeline_name = 'weather_full_load'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows, updated_rows = 0
--stage_rows = loaded_rows.

--Building_incremental
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows
  from stage.stg_audit_log
 where pipeline_name = 'building_incremental'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows + updated_rows
--Nếu không có dữ liệu mới thì loaded_rows = inserted_rows = updated_rows = 0.
--=> chính xác
--Train_incremental
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows
  from stage.stg_audit_log
 where pipeline_name = 'train_incremental'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows + updated_rows
--inserted_rows là số business key mớ
--updated_rows là số key cũ có row_hash thay đổi.

--weather_incremental
USE bi_warehouse;
GO
select top(1) status,
       loaded_rows,
       inserted_rows,
       updated_rows
  from stage.stg_audit_log
 where pipeline_name = 'weather_incremental'
 order by started_at desc;
--Kết quả mong đợi:
--status = 'SUCCESS'
--loaded_rows = inserted_rows + updated_rows
-- => Chính xác



--Kiểm tra dữ liệu trong bảng stage.stg_building; stage.stg_train; stage.stg_weather
USE bi_warehouse;
GO
select*
--from stage.stg_train;
--from stage.stg_weather;
from stage.stg_building;


USE bi_warehouse;
GO
select*
--FROM dds.dim_hour;
--FROM dds.dim_site;
--FROM dds.dim_date;
--FROM dds.dim_meter;
--FROM dds.dim_temperature_band;
FROM dds.dim_building;
--FROM dds.fact_energy_hourly;
FROM dds.fact_weather_hourly;
