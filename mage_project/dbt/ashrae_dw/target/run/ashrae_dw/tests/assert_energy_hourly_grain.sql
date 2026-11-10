
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_e650ccea08a7ebb3275e7f4676749387]
   as select energy_business_key, count(*) as occurrences
from "bi_warehouse"."dds"."fact_energy_hourly"
group by energy_business_key
having count(*) > 1;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_e650ccea08a7ebb3275e7f4676749387]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_e650ccea08a7ebb3275e7f4676749387]
  ;')