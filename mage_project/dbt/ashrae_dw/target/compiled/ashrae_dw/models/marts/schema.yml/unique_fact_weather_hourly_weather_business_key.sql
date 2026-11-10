
    
    

select
    weather_business_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."fact_weather_hourly"
where weather_business_key is not null
group by weather_business_key
having count(*) > 1


