
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_cb3b8ab1f48231572f82b4e8fe33ff38]
=======
    [dbt_test__audit.testview_812e35bf352e0ccc7b2570f113de2a35]
>>>>>>> origin/dev
   as 
    
    



select hour_key
from "bi_warehouse"."dds"."dim_hour"
where hour_key is null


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
    [dbt_test__audit.testview_cb3b8ab1f48231572f82b4e8fe33ff38]
=======
    [dbt_test__audit.testview_812e35bf352e0ccc7b2570f113de2a35]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_cb3b8ab1f48231572f82b4e8fe33ff38]
=======
    [dbt_test__audit.testview_812e35bf352e0ccc7b2570f113de2a35]
>>>>>>> origin/dev
  ;')