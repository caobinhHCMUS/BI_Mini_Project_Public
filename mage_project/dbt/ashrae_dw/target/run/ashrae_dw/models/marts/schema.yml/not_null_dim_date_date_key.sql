
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
=======
    [dbt_test__audit.testview_e686a54f6b1b6f56cad3b88ff9e87bb2]
>>>>>>> origin/dev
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

<<<<<<< HEAD
    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
=======
    [dbt_test__audit.testview_e686a54f6b1b6f56cad3b88ff9e87bb2]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_3ced6bc97edcb76d2191c6be5f7f893a]
=======
    [dbt_test__audit.testview_e686a54f6b1b6f56cad3b88ff9e87bb2]
>>>>>>> origin/dev
  ;')