
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
   as 
    
    



select meter_key
from "bi_warehouse"."dds"."dim_meter"
where meter_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
  ;')