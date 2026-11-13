
  
    USE [bi_warehouse];
    USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dq"."reject_train__dbt_tmp__dbt_tmp_vw" as with ranked as (
    select *, row_number() over (
        partition by try_convert(bigint, building_id), try_convert(int, meter), try_convert(datetime2(0), [timestamp])
        order by building_id
    ) as row_number_in_key
    from "bi_warehouse"."stage"."stg_train"
), raw_rejects as (
    select
        cast(building_id as nvarchar(100)) as building_id_raw,
        cast(meter as nvarchar(100)) as meter_raw,
        cast([timestamp] as nvarchar(100)) as timestamp_raw,
        cast(meter_reading as nvarchar(100)) as meter_reading_raw,
        case
            when try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < 0 then ''INVALID_BUILDING_ID''
            when try_convert(int, meter) is null or try_convert(int, meter) not between 0 and 3 then ''INVALID_METER_CODE''
            when try_convert(datetime2(0), [timestamp]) is null then ''INVALID_TIMESTAMP''
            when try_convert(float, meter_reading) is null or try_convert(float, meter_reading) < 0 then ''INVALID_METER_READING''
            when row_number_in_key > 1 then ''DUPLICATE_ENERGY_GRAIN''
        end as reject_reason
    from ranked
    where try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < 0
       or try_convert(int, meter) is null or try_convert(int, meter) not between 0 and 3
       or try_convert(datetime2(0), [timestamp]) is null
       or try_convert(float, meter_reading) is null or try_convert(float, meter_reading) < 0
       or row_number_in_key > 1
), missing_building as (
    select
        cast(t.building_id as nvarchar(100)) as building_id_raw,
        cast(t.meter_code as nvarchar(100)) as meter_raw,
        cast(t.reading_timestamp as nvarchar(100)) as timestamp_raw,
        cast(t.meter_reading as nvarchar(100)) as meter_reading_raw,
        ''MISSING_DIM_BUILDING'' as reject_reason
    from "bi_warehouse"."dw_stage"."stg_train" t
    left join "bi_warehouse"."dw_stage"."stg_building" b on t.building_id = b.building_id
    where b.building_id is null
)
select *, sysutcdatetime() as rejected_at from raw_rejects
union all
select *, sysutcdatetime() as rejected_at from missing_building;
    ')

EXEC('
            SELECT * INTO "bi_warehouse"."dq"."reject_train__dbt_tmp" FROM "bi_warehouse"."dq"."reject_train__dbt_tmp__dbt_tmp_vw" 
    OPTION (LABEL = ''dbt-sqlserver'');

        ')

    
    EXEC('DROP VIEW IF EXISTS dq.reject_train__dbt_tmp__dbt_tmp_vw')



    
    use [bi_warehouse];
    if EXISTS (
        SELECT *
        FROM sys.indexes with (nolock)
        WHERE name = 'dq_reject_train__dbt_tmp_cci'
        AND object_id=object_id('dq_reject_train__dbt_tmp')
    )
    DROP index "dq"."reject_train__dbt_tmp".dq_reject_train__dbt_tmp_cci
    CREATE CLUSTERED COLUMNSTORE INDEX dq_reject_train__dbt_tmp_cci
    ON "dq"."reject_train__dbt_tmp"

   


  