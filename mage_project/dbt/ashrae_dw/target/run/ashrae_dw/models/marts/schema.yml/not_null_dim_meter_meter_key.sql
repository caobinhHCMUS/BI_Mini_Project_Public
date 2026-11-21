
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
   as 
    
    



select meter_key
from "bi_warehouse"."dds"."dim_meter"
where meter_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
  ;')