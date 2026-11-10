
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_7ad8a9a0a2a086316382341a35a514f2]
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

    [dbt_test__audit.testview_7ad8a9a0a2a086316382341a35a514f2]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_7ad8a9a0a2a086316382341a35a514f2]
  ;')