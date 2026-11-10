USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dw_stage"."stg_building__dbt_tmp" as with ranked as (
    select
        try_convert(bigint, building_id) as building_id,
        try_convert(int, site_id) as site_id,
        nullif(ltrim(rtrim(primary_use)), '''') as primary_use,
        try_convert(bigint, square_feet) as square_feet,
        try_convert(int, year_built) as year_built,
        try_convert(int, floor_count) as floor_count,
        row_number() over (
            partition by try_convert(bigint, building_id)
            order by try_convert(bigint, building_id)
        ) as row_number_in_key
    from "bi_warehouse"."stage"."stg_building"
)
select
    building_id,
    site_id,
    coalesce(primary_use, ''Unknown'') as primary_use,
    square_feet,
    year_built,
    floor_count
from ranked
where building_id is not null
  and site_id >= 0
  and square_feet > 0
  and (year_built is null or year_built <= 2016)
  and row_number_in_key = 1;
    ')

