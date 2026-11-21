
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_576210742846f5a95c044194469dbea0]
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

    [dbt_test__audit.testview_576210742846f5a95c044194469dbea0]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_576210742846f5a95c044194469dbea0]
  ;')