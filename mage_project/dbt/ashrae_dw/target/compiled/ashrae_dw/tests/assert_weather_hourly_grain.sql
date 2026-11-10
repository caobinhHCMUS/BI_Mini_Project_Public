select weather_business_key, count(*) as occurrences
from "bi_warehouse"."dds"."fact_weather_hourly"
group by weather_business_key
having count(*) > 1