
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_cc3e969cfb9b51da96c6dd504b59c019]
=======
    [dbt_test__audit.testview_5ce32e2bd4bb33cbe6b0232046273788]
>>>>>>> origin/dev
   as 
    
    



select site_key
from "bi_warehouse"."dds"."dim_site"
where site_key is null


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
    [dbt_test__audit.testview_cc3e969cfb9b51da96c6dd504b59c019]
=======
    [dbt_test__audit.testview_5ce32e2bd4bb33cbe6b0232046273788]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_cc3e969cfb9b51da96c6dd504b59c019]
=======
    [dbt_test__audit.testview_5ce32e2bd4bb33cbe6b0232046273788]
>>>>>>> origin/dev
  ;')