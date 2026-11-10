
    
    

select
    meter_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_meter"
where meter_key is not null
group by meter_key
having count(*) > 1


