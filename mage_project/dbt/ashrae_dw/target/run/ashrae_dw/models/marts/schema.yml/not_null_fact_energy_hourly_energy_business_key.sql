
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_3855c6f6bf18a92aa8f770773f7689e8]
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

    [dbt_test__audit.testview_3855c6f6bf18a92aa8f770773f7689e8]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_3855c6f6bf18a92aa8f770773f7689e8]
  ;')