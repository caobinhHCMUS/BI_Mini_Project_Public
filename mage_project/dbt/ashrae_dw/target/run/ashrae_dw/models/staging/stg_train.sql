USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dw_stage"."stg_train__dbt_tmp" as with ranked as (
    select
        try_convert(bigint, building_id) as building_id,
        try_convert(int, meter) as meter_code,
        try_convert(datetime2(0), [timestamp]) as reading_timestamp,
        try_convert(float, meter_reading) as meter_reading,
        row_number() over (
            partition by
                try_convert(bigint, building_id),
                try_convert(int, meter),
                try_convert(datetime2(0), [timestamp])
            order by try_convert(bigint, building_id)
        ) as row_number_in_key
    from "bi_warehouse"."stage"."stg_train"
)
select building_id, meter_code, reading_timestamp, meter_reading
from ranked
where building_id >= 0
  and meter_code between 0 and 3
  and reading_timestamp is not null
  and meter_reading >= 0
  and row_number_in_key = 1;
    ')

