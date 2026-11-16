
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_fde991ae68e0b365c695f4e96001c680]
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

    [dbt_test__audit.testview_fde991ae68e0b365c695f4e96001c680]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_fde991ae68e0b365c695f4e96001c680]
  ;')