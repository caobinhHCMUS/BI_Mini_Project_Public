{% set rank_columns = dq_rank_columns('stg_building', 'raw') %}
with ranked as (
    select raw.*{% if rank_columns %},
        {{ rank_columns }}{% endif %}
    from {{ source('stage', 'stg_building') }} as raw
), checked as (
    select ranked.*, {{ dq_first_error('stg_building', 'ranked') }} as dq_error_code
    from ranked
)
select
    building_id,
    site_id,
    coalesce(nullif(ltrim(rtrim(primary_use)), ''), 'Unknown') as primary_use,
    square_feet,
    year_built,
    floor_count
from checked
where dq_error_code is null
