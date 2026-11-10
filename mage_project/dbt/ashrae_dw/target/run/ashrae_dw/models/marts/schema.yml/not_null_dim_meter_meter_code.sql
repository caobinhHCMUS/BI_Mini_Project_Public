
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_4bfe692c281db44ef1abad0e025d82fc]
   as 
    
    



select meter_code
from "bi_warehouse"."dds"."dim_meter"
where meter_code is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_4bfe692c281db44ef1abad0e025d82fc]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_4bfe692c281db44ef1abad0e025d82fc]
  ;')