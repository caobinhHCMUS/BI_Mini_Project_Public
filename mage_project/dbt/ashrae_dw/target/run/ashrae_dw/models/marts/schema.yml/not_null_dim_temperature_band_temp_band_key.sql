
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_433f53a9efaa282794cdb0d862b91643]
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

    [dbt_test__audit.testview_433f53a9efaa282794cdb0d862b91643]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_433f53a9efaa282794cdb0d862b91643]
  ;')