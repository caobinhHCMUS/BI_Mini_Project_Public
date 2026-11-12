with ranked as (
    select
        try_convert(bigint, building_id) as building_id,
        try_convert(int, site_id) as site_id,
        nullif(ltrim(rtrim(primary_use)), '') as primary_use,
        try_convert(bigint, square_feet) as square_feet,
        try_convert(int, year_built) as year_built,
        try_convert(int, floor_count) as floor_count,
        row_number() over (
            partition by try_convert(bigint, building_id)
            order by try_convert(bigint, building_id)
        ) as row_number_in_key
    from {{ source('stage', 'stg_building') }}
)
select
    building_id,
    site_id,
    coalesce(primary_use, 'Unknown') as primary_use,
    square_feet,
    year_built,
    floor_count
from ranked
where building_id >= {{ dq_rule('building', 'building_id_min') }}
  and site_id >= {{ dq_rule('building', 'site_id_min') }}
  and square_feet >= {{ dq_rule('building', 'square_feet_min') }}
  and (year_built is null or year_built <= {{ dq_rule('building', 'year_built_max') }})
  and row_number_in_key = 1
