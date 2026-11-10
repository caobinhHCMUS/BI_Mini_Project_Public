
    
    

select
    building_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_building"
where building_key is not null
group by building_key
having count(*) > 1


