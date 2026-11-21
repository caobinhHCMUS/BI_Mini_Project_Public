
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
=======
    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
>>>>>>> origin/dev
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

<<<<<<< HEAD
    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
=======
    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_66aa40c4fa19b034efaf631e47b4d5a9]
=======
    [dbt_test__audit.testview_f47d2e6c597ffcc3d5c1521a783ef32e]
>>>>>>> origin/dev
  ;')