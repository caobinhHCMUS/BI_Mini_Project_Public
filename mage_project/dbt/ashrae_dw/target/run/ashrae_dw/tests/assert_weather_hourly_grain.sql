
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_8b478c00e3efad15e23749ae3e4d23bf]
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

    [dbt_test__audit.testview_8b478c00e3efad15e23749ae3e4d23bf]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_8b478c00e3efad15e23749ae3e4d23bf]
  ;')