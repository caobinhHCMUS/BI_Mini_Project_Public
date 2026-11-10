
    
    

with child as (
    select meter_key as from_field
    from "bi_warehouse"."dds"."fact_energy_hourly"
    where meter_key is not null
),

parent as (
    select meter_key as to_field
    from "bi_warehouse"."dds"."dim_meter"
)

select
    from_field

from child
left join parent
    on child.from_field = parent.to_field

where parent.to_field is null


