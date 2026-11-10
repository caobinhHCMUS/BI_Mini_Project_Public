
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_79964f8176d58785dd1744e03c824695]
   as 
    
    



select weather_business_key
from "bi_warehouse"."dds"."fact_weather_hourly"
where weather_business_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_79964f8176d58785dd1744e03c824695]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_79964f8176d58785dd1744e03c824695]
  ;')