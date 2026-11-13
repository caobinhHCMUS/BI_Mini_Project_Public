
  
    USE [bi_warehouse];
    USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dq"."reject_building__dbt_tmp__dbt_tmp_vw" as with ranked as (
    select *, row_number() over (partition by try_convert(bigint, building_id) order by building_id) as row_number_in_key
    from "bi_warehouse"."stage"."stg_building"
)
select
    cast(building_id as nvarchar(100)) as building_id_raw,
    cast(site_id as nvarchar(100)) as site_id_raw,
    cast(square_feet as nvarchar(100)) as square_feet_raw,
    cast(year_built as nvarchar(100)) as year_built_raw,
    case
        when try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < 0 then ''INVALID_BUILDING_ID''
        when try_convert(int, site_id) is null or try_convert(int, site_id) < 0 then ''INVALID_SITE_ID''
        when try_convert(bigint, square_feet) is null or try_convert(bigint, square_feet) < 1 then ''INVALID_SQUARE_FEET''
        when year_built is not null and try_convert(int, year_built) is null then ''INVALID_YEAR_BUILT''
        when try_convert(int, year_built) > 2016 then ''YEAR_BUILT_AFTER_2016''
        when row_number_in_key > 1 then ''DUPLICATE_BUILDING_ID''
    end as reject_reason,
    sysutcdatetime() as rejected_at
from ranked
where try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < 0
   or try_convert(int, site_id) is null or try_convert(int, site_id) < 0
   or try_convert(bigint, square_feet) is null or try_convert(bigint, square_feet) < 1
   or (year_built is not null and try_convert(int, year_built) is null)
   or try_convert(int, year_built) > 2016
   or row_number_in_key > 1;
    ')

EXEC('
            SELECT * INTO "bi_warehouse"."dq"."reject_building__dbt_tmp" FROM "bi_warehouse"."dq"."reject_building__dbt_tmp__dbt_tmp_vw" 
    OPTION (LABEL = ''dbt-sqlserver'');

        ')

    
    EXEC('DROP VIEW IF EXISTS dq.reject_building__dbt_tmp__dbt_tmp_vw')



    
    use [bi_warehouse];
    if EXISTS (
        SELECT *
        FROM sys.indexes with (nolock)
        WHERE name = 'dq_reject_building__dbt_tmp_cci'
        AND object_id=object_id('dq_reject_building__dbt_tmp')
    )
    DROP index "dq"."reject_building__dbt_tmp".dq_reject_building__dbt_tmp_cci
    CREATE CLUSTERED COLUMNSTORE INDEX dq_reject_building__dbt_tmp_cci
    ON "dq"."reject_building__dbt_tmp"

   


  