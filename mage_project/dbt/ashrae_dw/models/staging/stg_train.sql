-- depends_on: {{ ref('stg_building') }}
{% set rank_columns = dq_rank_columns('stg_train', 'raw') %}
with ranked as (
    select raw.*{% if rank_columns %},
        {{ rank_columns }}{% endif %}
    from {{ source('stage', 'stg_train') }} as raw
), checked as (
    select ranked.*, {{ dq_first_error('stg_train', 'ranked') }} as dq_error_code
    from ranked
)
select
    building_id,
    meter as meter_code,
    [timestamp] as reading_timestamp,
    meter_reading
from checked
where dq_error_code is null
