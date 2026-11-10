
    
    

with child as (
    select site_key as from_field
    from "bi_warehouse"."dds"."fact_weather_hourly"
    where site_key is not null
),

parent as (
    select site_key as to_field
    from "bi_warehouse"."dds"."dim_site"
)

select
    from_field

from child
left join parent
    on child.from_field = parent.to_field

where parent.to_field is null


