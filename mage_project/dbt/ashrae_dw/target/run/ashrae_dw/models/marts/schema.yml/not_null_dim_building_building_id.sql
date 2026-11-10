
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_b64dfe0fcb6966f0c2c1f538e370398b]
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

    [dbt_test__audit.testview_b64dfe0fcb6966f0c2c1f538e370398b]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_b64dfe0fcb6966f0c2c1f538e370398b]
  ;')