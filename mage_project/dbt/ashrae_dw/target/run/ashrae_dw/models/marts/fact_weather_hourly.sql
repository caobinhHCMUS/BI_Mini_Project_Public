
      
  
    USE [bi_warehouse];
    USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."fact_weather_hourly__dbt_tmp_vw" as 

select
    convert(varchar(64), hashbytes(''SHA2_256'', concat(''WEATHER|'', w.site_id, ''|'', convert(varchar(19), w.observation_timestamp, 126))), 2) as weather_fact_key,
    concat(w.site_id, ''|'', convert(varchar(19), w.observation_timestamp, 126)) as weather_business_key,
    d.date_key,
    h.hour_key,
    s.site_key,
    w.air_temperature_c,
    w.dew_temperature_c,
    w.sea_level_pressure,
    w.wind_speed,
    w.wind_direction,
    w.cloud_coverage,
    w.precip_depth_1_hr,
    cast(1 as int) as weather_observation_count
from "bi_warehouse"."dw_stage"."stg_weather" w
join "bi_warehouse"."dds"."dim_date" d on cast(w.observation_timestamp as date) = d.full_date
join "bi_warehouse"."dds"."dim_hour" h on datepart(hour, w.observation_timestamp) = h.hour_of_day
join "bi_warehouse"."dds"."dim_site" s on w.site_id = s.site_id;
    ')

EXEC('
            SELECT * INTO "bi_warehouse"."dds"."fact_weather_hourly" FROM "bi_warehouse"."dds"."fact_weather_hourly__dbt_tmp_vw" 
    OPTION (LABEL = ''dbt-sqlserver'');

        ')

    
    EXEC('DROP VIEW IF EXISTS dds.fact_weather_hourly__dbt_tmp_vw')



    
    use [bi_warehouse];
    if EXISTS (
        SELECT *
        FROM sys.indexes with (nolock)
        WHERE name = 'dds_fact_weather_hourly_cci'
        AND object_id=object_id('dds_fact_weather_hourly')
    )
    DROP index "dds"."fact_weather_hourly".dds_fact_weather_hourly_cci
    CREATE CLUSTERED COLUMNSTORE INDEX dds_fact_weather_hourly_cci
    ON "dds"."fact_weather_hourly"

   


  
  