
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_d9bf6aa566e0074d1a04c80e616de8ff]
   as 
    
    



select building_id
from "bi_warehouse"."dds"."dim_building"
where building_id is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_d9bf6aa566e0074d1a04c80e616de8ff]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_d9bf6aa566e0074d1a04c80e616de8ff]
  ;')