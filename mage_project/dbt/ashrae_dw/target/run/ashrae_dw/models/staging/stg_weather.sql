USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dw_stage"."stg_weather__dbt_tmp" as with ranked as (
    select
        try_convert(int, site_id) as site_id,
        try_convert(datetime2(0), [timestamp]) as observation_timestamp,
        try_convert(float, air_temperature) as air_temperature_c,
        try_convert(float, dew_temperature) as dew_temperature_c,
        try_convert(float, sea_level_pressure) as sea_level_pressure,
        try_convert(float, wind_speed) as wind_speed,
        try_convert(float, wind_direction) as wind_direction,
        try_convert(float, cloud_coverage) as cloud_coverage,
        try_convert(float, precip_depth_1_hr) as precip_depth_1_hr,
        row_number() over (
            partition by try_convert(int, site_id), try_convert(datetime2(0), [timestamp])
            order by try_convert(int, site_id)
        ) as row_number_in_key
    from "bi_warehouse"."stage"."stg_weather"
)
select
    site_id,
    observation_timestamp,
    air_temperature_c,
    dew_temperature_c,
    sea_level_pressure,
    wind_speed,
    wind_direction,
    cloud_coverage,
    precip_depth_1_hr
from ranked
where site_id >= 0
  and observation_timestamp is not null
  and (wind_speed is null or wind_speed >= 0)
  and (wind_direction is null or wind_direction between 0 and 360)
  and (cloud_coverage is null or cloud_coverage between 0 and 9)
  and (precip_depth_1_hr is null or precip_depth_1_hr >= 0)
  and row_number_in_key = 1;
    ')

