
    
    

select
    meter_code as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_meter"
where meter_code is not null
group by meter_code
having count(*) > 1


