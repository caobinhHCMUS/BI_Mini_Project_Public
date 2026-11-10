
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_ba67d695c0eb30e621a5b71e724ba913]
   as 
    
    

select
    building_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_building"
where building_key is not null
group by building_key
having count(*) > 1


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_ba67d695c0eb30e621a5b71e724ba913]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_ba67d695c0eb30e621a5b71e724ba913]
  ;')