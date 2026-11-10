
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_5bdb96aa4ca2525c5b398da5e483d5d4]
   as 
    
    



select temp_band_key
from "bi_warehouse"."dds"."dim_temperature_band"
where temp_band_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_5bdb96aa4ca2525c5b398da5e483d5d4]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_5bdb96aa4ca2525c5b398da5e483d5d4]
  ;')