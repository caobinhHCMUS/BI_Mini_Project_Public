-- depends_on: {{ ref('stg_building') }}
{% set rank_columns = dq_rank_columns('stg_weather', 'raw') %}
{% set match = dq_first_match('stg_weather', 'ranked') %}
with ranked as (
    select raw.*{% if rank_columns %},
        {{ rank_columns }}{% endif %}
    from {{ source('stage', 'stg_weather') }} as raw
), checked as (
    select ranked.*,
        {{ match['error_code'] }} as dq_error_code,
        {{ match['rule_id'] }} as dq_rule_id
    from ranked
)
select
    cast(site_id as nvarchar(100)) as site_id_raw,
    cast([timestamp] as nvarchar(100)) as timestamp_raw,
    cast(wind_speed as nvarchar(100)) as wind_speed_raw,
    cast(wind_direction as nvarchar(100)) as wind_direction_raw,
    cast(cloud_coverage as nvarchar(100)) as cloud_coverage_raw,
    cast(precip_depth_1_hr as nvarchar(100)) as precip_depth_1_hr_raw,
    dq_rule_id as rule_id,
    dq_error_code as error_code,
    dq_error_code as reject_reason,
    sysutcdatetime() as rejected_at
from checked
where dq_error_code is not null
