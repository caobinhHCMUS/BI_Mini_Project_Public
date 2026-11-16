
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_126c56e182105b3ea76f3c09cc36c0a2]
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

    [dbt_test__audit.testview_126c56e182105b3ea76f3c09cc36c0a2]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_126c56e182105b3ea76f3c09cc36c0a2]
  ;')