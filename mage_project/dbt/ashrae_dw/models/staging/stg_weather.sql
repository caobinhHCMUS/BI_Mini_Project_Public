-- depends_on: {{ ref('stg_building') }}
{% set rank_columns = dq_rank_columns('stg_weather', 'raw') %}
with ranked as (
    select raw.*{% if rank_columns %},
        {{ rank_columns }}{% endif %}
    from {{ source('stage', 'stg_weather') }} as raw
), checked as (
    select ranked.*, {{ dq_first_error('stg_weather', 'ranked') }} as dq_error_code
    from ranked
)
select
    site_id,
    [timestamp] as observation_timestamp,
    air_temperature as air_temperature_c,
    dew_temperature as dew_temperature_c,
    sea_level_pressure,
    wind_speed,
    wind_direction,
    cloud_coverage,
    precip_depth_1_hr
from checked
where dq_error_code is null
