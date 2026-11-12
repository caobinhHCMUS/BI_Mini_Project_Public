with ranked as (
    select *, row_number() over (partition by try_convert(bigint, building_id) order by building_id) as row_number_in_key
    from {{ source('stage', 'stg_building') }}
)
select
    cast(building_id as nvarchar(100)) as building_id_raw,
    cast(site_id as nvarchar(100)) as site_id_raw,
    cast(square_feet as nvarchar(100)) as square_feet_raw,
    cast(year_built as nvarchar(100)) as year_built_raw,
    case
        when try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < {{ dq_rule('building', 'building_id_min') }} then 'INVALID_BUILDING_ID'
        when try_convert(int, site_id) is null or try_convert(int, site_id) < {{ dq_rule('building', 'site_id_min') }} then 'INVALID_SITE_ID'
        when try_convert(bigint, square_feet) is null or try_convert(bigint, square_feet) < {{ dq_rule('building', 'square_feet_min') }} then 'INVALID_SQUARE_FEET'
        when year_built is not null and try_convert(int, year_built) is null then 'INVALID_YEAR_BUILT'
        when try_convert(int, year_built) > {{ dq_rule('building', 'year_built_max') }} then 'YEAR_BUILT_AFTER_2016'
        when row_number_in_key > 1 then 'DUPLICATE_BUILDING_ID'
    end as reject_reason,
    sysutcdatetime() as rejected_at
from ranked
where try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < {{ dq_rule('building', 'building_id_min') }}
   or try_convert(int, site_id) is null or try_convert(int, site_id) < {{ dq_rule('building', 'site_id_min') }}
   or try_convert(bigint, square_feet) is null or try_convert(bigint, square_feet) < {{ dq_rule('building', 'square_feet_min') }}
   or (year_built is not null and try_convert(int, year_built) is null)
   or try_convert(int, year_built) > {{ dq_rule('building', 'year_built_max') }}
   or row_number_in_key > 1
