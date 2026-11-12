with ranked as (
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
    from {{ source('stage', 'stg_weather') }}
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
where site_id >= {{ dq_rule('weather', 'site_id_min') }}
  and observation_timestamp is not null
  and (wind_speed is null or wind_speed >= {{ dq_rule('weather', 'wind_speed_min') }})
  and (wind_direction is null or wind_direction between {{ dq_rule('weather', 'wind_direction_min') }} and {{ dq_rule('weather', 'wind_direction_max') }})
  and (cloud_coverage is null or cloud_coverage between {{ dq_rule('weather', 'cloud_coverage_min') }} and {{ dq_rule('weather', 'cloud_coverage_max') }})
  and (precip_depth_1_hr is null or precip_depth_1_hr >= {{ dq_rule('weather', 'precip_depth_min') }})
  and row_number_in_key = 1
