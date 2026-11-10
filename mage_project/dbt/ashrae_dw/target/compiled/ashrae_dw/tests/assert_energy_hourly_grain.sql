select energy_business_key, count(*) as occurrences
from "bi_warehouse"."dds"."fact_energy_hourly"
group by energy_business_key
having count(*) > 1