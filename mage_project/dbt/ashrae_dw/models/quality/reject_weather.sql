with ranked as (
    select *, row_number() over (
        partition by try_convert(int, site_id), try_convert(datetime2(0), [timestamp])
        order by site_id
    ) as row_number_in_key
    from {{ source('stage', 'stg_weather') }}
)
select
    cast(site_id as nvarchar(100)) as site_id_raw,
    cast([timestamp] as nvarchar(100)) as timestamp_raw,
    cast(wind_speed as nvarchar(100)) as wind_speed_raw,
    cast(wind_direction as nvarchar(100)) as wind_direction_raw,
    cast(cloud_coverage as nvarchar(100)) as cloud_coverage_raw,
    cast(precip_depth_1_hr as nvarchar(100)) as precip_depth_1_hr_raw,
    case
        when try_convert(int, site_id) is null or try_convert(int, site_id) < {{ dq_rule('weather', 'site_id_min') }} then 'INVALID_SITE_ID'
        when try_convert(datetime2(0), [timestamp]) is null then 'INVALID_TIMESTAMP'
        when try_convert(float, wind_speed) < {{ dq_rule('weather', 'wind_speed_min') }} then 'INVALID_WIND_SPEED'
        when try_convert(float, wind_direction) not between {{ dq_rule('weather', 'wind_direction_min') }} and {{ dq_rule('weather', 'wind_direction_max') }} then 'INVALID_WIND_DIRECTION'
        when try_convert(float, cloud_coverage) not between {{ dq_rule('weather', 'cloud_coverage_min') }} and {{ dq_rule('weather', 'cloud_coverage_max') }} then 'INVALID_CLOUD_COVERAGE'
        when try_convert(float, precip_depth_1_hr) < {{ dq_rule('weather', 'precip_depth_min') }} then 'INVALID_PRECIP_DEPTH'
        when row_number_in_key > 1 then 'DUPLICATE_WEATHER_GRAIN'
    end as reject_reason,
    sysutcdatetime() as rejected_at
from ranked
where try_convert(int, site_id) is null or try_convert(int, site_id) < {{ dq_rule('weather', 'site_id_min') }}
   or try_convert(datetime2(0), [timestamp]) is null
   or try_convert(float, wind_speed) < {{ dq_rule('weather', 'wind_speed_min') }}
   or try_convert(float, wind_direction) not between {{ dq_rule('weather', 'wind_direction_min') }} and {{ dq_rule('weather', 'wind_direction_max') }}
   or try_convert(float, cloud_coverage) not between {{ dq_rule('weather', 'cloud_coverage_min') }} and {{ dq_rule('weather', 'cloud_coverage_max') }}
   or try_convert(float, precip_depth_1_hr) < {{ dq_rule('weather', 'precip_depth_min') }}
   or row_number_in_key > 1
