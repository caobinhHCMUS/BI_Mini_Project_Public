
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_5e30fb9fd8355937d06e110b1307da59]
   as 
    
    



select hour_key
from "bi_warehouse"."dds"."dim_hour"
where hour_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_5e30fb9fd8355937d06e110b1307da59]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_5e30fb9fd8355937d06e110b1307da59]
  ;')