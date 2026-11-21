
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_50c81edca4675b4fe4288954f3f16497]
=======
    [dbt_test__audit.testview_f0887544f6f2a2388ed1aefdd35d64ae]
>>>>>>> origin/dev
   as 
    
    



select building_key
from "bi_warehouse"."dds"."dim_building"
where building_key is null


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
    [dbt_test__audit.testview_50c81edca4675b4fe4288954f3f16497]
=======
    [dbt_test__audit.testview_f0887544f6f2a2388ed1aefdd35d64ae]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_50c81edca4675b4fe4288954f3f16497]
=======
    [dbt_test__audit.testview_f0887544f6f2a2388ed1aefdd35d64ae]
>>>>>>> origin/dev
  ;')