
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_0554e3edf1973a990b4a45cb4014963b]
   as 
    
    



select energy_business_key
from "bi_warehouse"."dds"."fact_energy_hourly"
where energy_business_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_0554e3edf1973a990b4a45cb4014963b]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_0554e3edf1973a990b4a45cb4014963b]
  ;')