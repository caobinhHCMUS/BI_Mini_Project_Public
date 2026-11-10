
      

    
        
            delete from "bi_warehouse"."dds"."fact_weather_hourly"
            where (
                weather_business_key) in (
                select (weather_business_key)
                from "bi_warehouse"."dds"."fact_weather_hourly__dbt_tmp"
            )
    OPTION (LABEL = 'dbt-sqlserver');

        
    

    insert into "bi_warehouse"."dds"."fact_weather_hourly" ("weather_fact_key", "weather_business_key", "date_key", "hour_key", "site_key", "air_temperature_c", "dew_temperature_c", "sea_level_pressure", "wind_speed", "wind_direction", "cloud_coverage", "precip_depth_1_hr", "weather_observation_count")
    (
        select "weather_fact_key", "weather_business_key", "date_key", "hour_key", "site_key", "air_temperature_c", "dew_temperature_c", "sea_level_pressure", "wind_speed", "wind_direction", "cloud_coverage", "precip_depth_1_hr", "weather_observation_count"
        from "bi_warehouse"."dds"."fact_weather_hourly__dbt_tmp"
    )
    OPTION (LABEL = 'dbt-sqlserver');


  