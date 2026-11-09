{{ config(materialized='incremental', incremental_strategy='delete+insert', unique_key='weather_business_key') }}

select
    convert(varchar(64), hashbytes('SHA2_256', concat('WEATHER|', w.site_id, '|', convert(varchar(19), w.observation_timestamp, 126))), 2) as weather_fact_key,
    concat(w.site_id, '|', convert(varchar(19), w.observation_timestamp, 126)) as weather_business_key,
    d.date_key,
    h.hour_key,
    s.site_key,
    w.air_temperature_c,
    w.dew_temperature_c,
    w.sea_level_pressure,
    w.wind_speed,
    w.wind_direction,
    w.cloud_coverage,
    w.precip_depth_1_hr,
    cast(1 as int) as weather_observation_count
from {{ ref('stg_weather') }} w
join {{ ref('dim_date') }} d on cast(w.observation_timestamp as date) = d.full_date
join {{ ref('dim_hour') }} h on datepart(hour, w.observation_timestamp) = h.hour_of_day
join {{ ref('site') }} s on w.site_id = s.site_id
