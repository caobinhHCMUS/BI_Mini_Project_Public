USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dw_int"."int_energy_enriched__dbt_tmp" as select
    t.building_id,
    t.meter_code,
    t.reading_timestamp,
    t.meter_reading,
    b.site_id,
    w.air_temperature_c,
    case
        when w.air_temperature_c is null then 0
        when w.air_temperature_c < 15 then 1
        when w.air_temperature_c < 25 then 2
        when w.air_temperature_c < 35 then 3
        else 4
    end as temp_band_key
from "bi_warehouse"."dw_stage"."stg_train" t
join "bi_warehouse"."dw_stage"."stg_building" b on t.building_id = b.building_id
left join "bi_warehouse"."dw_stage"."stg_weather" w
    on b.site_id = w.site_id
   and t.reading_timestamp = w.observation_timestamp;
    ')

