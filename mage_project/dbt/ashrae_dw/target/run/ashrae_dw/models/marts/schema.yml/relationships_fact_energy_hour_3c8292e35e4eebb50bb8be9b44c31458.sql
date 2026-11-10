
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_886a383d6f5417a86d93af3248b34b77]
   as 
    
    

with child as (
    select building_key as from_field
    from "bi_warehouse"."dds"."fact_energy_hourly"
    where building_key is not null
),

parent as (
    select building_key as to_field
    from "bi_warehouse"."dds"."dim_building"
)

select
    from_field

from child
left join parent
    on child.from_field = parent.to_field

where parent.to_field is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_886a383d6f5417a86d93af3248b34b77]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_886a383d6f5417a86d93af3248b34b77]
  ;')