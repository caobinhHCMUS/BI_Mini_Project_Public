
      
  
    USE [bi_warehouse];
    USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."fact_energy_hourly__dbt_tmp_vw" as 

select
    convert(varchar(64), hashbytes(''SHA2_256'', concat(''ENERGY|'', e.building_id, ''|'', e.meter_code, ''|'', convert(varchar(19), e.reading_timestamp, 126))), 2) as energy_fact_key,
    concat(e.building_id, ''|'', e.meter_code, ''|'', convert(varchar(19), e.reading_timestamp, 126)) as energy_business_key,
    d.date_key,
    h.hour_key,
    b.building_key,
    s.site_key,
    m.meter_key,
    e.temp_band_key,
    e.meter_reading as reading_raw,
    case when e.meter_code = 0 and e.site_id <> 0 then e.meter_reading end as reading_kwh_equivalent,
    cast(1 as int) as reading_count,
    case when e.meter_reading = 0 then 1 else 0 end as zero_reading_flag,
    cast(null as int) as high_reading_flag,
    case when e.meter_code = 0 and e.site_id <> 0 then ''CONVERTED'' else ''NOT_CONVERTED'' end as conversion_status
from "bi_warehouse"."dw_int"."int_energy_enriched" e
join "bi_warehouse"."dds"."dim_date" d on cast(e.reading_timestamp as date) = d.full_date
join "bi_warehouse"."dds"."dim_hour" h on datepart(hour, e.reading_timestamp) = h.hour_of_day
join "bi_warehouse"."dds"."dim_building" b on e.building_id = b.building_id
join "bi_warehouse"."dds"."dim_site" s on e.site_id = s.site_id
join "bi_warehouse"."dds"."dim_meter" m on e.meter_code = m.meter_code;
    ')

EXEC('
            SELECT * INTO "bi_warehouse"."dds"."fact_energy_hourly" FROM "bi_warehouse"."dds"."fact_energy_hourly__dbt_tmp_vw" 
    OPTION (LABEL = ''dbt-sqlserver'');

        ')

    
    EXEC('DROP VIEW IF EXISTS dds.fact_energy_hourly__dbt_tmp_vw')



    
    use [bi_warehouse];
    if EXISTS (
        SELECT *
        FROM sys.indexes with (nolock)
        WHERE name = 'dds_fact_energy_hourly_cci'
        AND object_id=object_id('dds_fact_energy_hourly')
    )
    DROP index "dds"."fact_energy_hourly".dds_fact_energy_hourly_cci
    CREATE CLUSTERED COLUMNSTORE INDEX dds_fact_energy_hourly_cci
    ON "dds"."fact_energy_hourly"

   


  
  