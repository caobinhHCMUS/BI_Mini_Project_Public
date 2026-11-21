
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_be0f4971e356bb00d2a79b6981405dad]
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

    [dbt_test__audit.testview_be0f4971e356bb00d2a79b6981405dad]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_be0f4971e356bb00d2a79b6981405dad]
  ;')