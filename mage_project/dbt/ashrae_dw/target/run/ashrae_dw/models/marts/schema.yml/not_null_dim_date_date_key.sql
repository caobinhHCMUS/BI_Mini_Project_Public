
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
   as 
    
    



select date_key
from "bi_warehouse"."dds"."dim_date"
where date_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
  ;')