
    
    

with all_values as (

    select
        meter_code as value_field,
        count(*) as n_records

    from "bi_warehouse"."dds"."dim_meter"
    group by meter_code

)

select *
from all_values
where value_field not in (
    '0','1','2','3'
)


