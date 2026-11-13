
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_b96cfd71d5e004760c156b8a3c6ef5f9]
   as select weather_business_key, count(*) as occurrences
from "bi_warehouse"."dds"."fact_weather_hourly"
group by weather_business_key
having count(*) > 1;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_b96cfd71d5e004760c156b8a3c6ef5f9]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_b96cfd71d5e004760c156b8a3c6ef5f9]
  ;')