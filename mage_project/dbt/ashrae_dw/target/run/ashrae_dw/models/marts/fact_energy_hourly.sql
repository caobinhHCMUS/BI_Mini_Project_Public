
      

    
        
            delete from "bi_warehouse"."dds"."fact_energy_hourly"
            where (
                energy_business_key) in (
                select (energy_business_key)
                from "bi_warehouse"."dds"."fact_energy_hourly__dbt_tmp"
            )
    OPTION (LABEL = 'dbt-sqlserver');

        
    

    insert into "bi_warehouse"."dds"."fact_energy_hourly" ("energy_fact_key", "energy_business_key", "date_key", "hour_key", "building_key", "site_key", "meter_key", "temp_band_key", "reading_raw", "reading_kwh_equivalent", "reading_count", "zero_reading_flag", "high_reading_flag", "conversion_status")
    (
        select "energy_fact_key", "energy_business_key", "date_key", "hour_key", "building_key", "site_key", "meter_key", "temp_band_key", "reading_raw", "reading_kwh_equivalent", "reading_count", "zero_reading_flag", "high_reading_flag", "conversion_status"
        from "bi_warehouse"."dds"."fact_energy_hourly__dbt_tmp"
    )
    OPTION (LABEL = 'dbt-sqlserver');


  