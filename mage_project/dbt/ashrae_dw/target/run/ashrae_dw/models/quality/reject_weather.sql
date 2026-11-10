
  
    USE [bi_warehouse];
    USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dq"."reject_weather__dbt_tmp__dbt_tmp_vw" as with ranked as (
    select *, row_number() over (
        partition by try_convert(int, site_id), try_convert(datetime2(0), [timestamp])
        order by site_id
    ) as row_number_in_key
    from "bi_warehouse"."stage"."stg_weather"
)
select
    cast(site_id as nvarchar(100)) as site_id_raw,
    cast([timestamp] as nvarchar(100)) as timestamp_raw,
    cast(wind_speed as nvarchar(100)) as wind_speed_raw,
    cast(wind_direction as nvarchar(100)) as wind_direction_raw,
    cast(cloud_coverage as nvarchar(100)) as cloud_coverage_raw,
    cast(precip_depth_1_hr as nvarchar(100)) as precip_depth_1_hr_raw,
    case
        when try_convert(int, site_id) is null or try_convert(int, site_id) < 0 then ''INVALID_SITE_ID''
        when try_convert(datetime2(0), [timestamp]) is null then ''INVALID_TIMESTAMP''
        when try_convert(float, wind_speed) < 0 then ''INVALID_WIND_SPEED''
        when try_convert(float, wind_direction) not between 0 and 360 then ''INVALID_WIND_DIRECTION''
        when try_convert(float, cloud_coverage) not between 0 and 9 then ''INVALID_CLOUD_COVERAGE''
        when try_convert(float, precip_depth_1_hr) < 0 then ''INVALID_PRECIP_DEPTH''
        when row_number_in_key > 1 then ''DUPLICATE_WEATHER_GRAIN''
    end as reject_reason,
    sysutcdatetime() as rejected_at
from ranked
where try_convert(int, site_id) is null or try_convert(int, site_id) < 0
   or try_convert(datetime2(0), [timestamp]) is null
   or try_convert(float, wind_speed) < 0
   or try_convert(float, wind_direction) not between 0 and 360
   or try_convert(float, cloud_coverage) not between 0 and 9
   or try_convert(float, precip_depth_1_hr) < 0
   or row_number_in_key > 1;
    ')

EXEC('
            SELECT * INTO "bi_warehouse"."dq"."reject_weather__dbt_tmp" FROM "bi_warehouse"."dq"."reject_weather__dbt_tmp__dbt_tmp_vw" 
    OPTION (LABEL = ''dbt-sqlserver'');

        ')

    
    EXEC('DROP VIEW IF EXISTS dq.reject_weather__dbt_tmp__dbt_tmp_vw')



    
    use [bi_warehouse];
    if EXISTS (
        SELECT *
        FROM sys.indexes with (nolock)
        WHERE name = 'dq_reject_weather__dbt_tmp_cci'
        AND object_id=object_id('dq_reject_weather__dbt_tmp')
    )
    DROP index "dq"."reject_weather__dbt_tmp".dq_reject_weather__dbt_tmp_cci
    CREATE CLUSTERED COLUMNSTORE INDEX dq_reject_weather__dbt_tmp_cci
    ON "dq"."reject_weather__dbt_tmp"

   


  