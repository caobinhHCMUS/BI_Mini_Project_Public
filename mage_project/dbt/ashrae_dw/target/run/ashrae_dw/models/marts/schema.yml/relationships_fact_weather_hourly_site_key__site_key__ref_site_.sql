
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_409b1e052b68fa8fbd438b7045a9c124]
   as 
    
    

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


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_409b1e052b68fa8fbd438b7045a9c124]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_409b1e052b68fa8fbd438b7045a9c124]
  ;')