
    
    

select
    energy_business_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."fact_energy_hourly"
where energy_business_key is not null
group by energy_business_key
having count(*) > 1


