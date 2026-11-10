
    
    

select
    building_id as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_building"
where building_id is not null
group by building_id
having count(*) > 1


