
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_aceb626928a639772c73d9769e3173c0]
=======
    [dbt_test__audit.testview_6b4c197b543b4ba6c07e8d73fc0f0ab5]
>>>>>>> origin/dev
   as 
    
    



select site_id
from "bi_warehouse"."dds"."dim_site"
where site_id is null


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
    [dbt_test__audit.testview_aceb626928a639772c73d9769e3173c0]
=======
    [dbt_test__audit.testview_6b4c197b543b4ba6c07e8d73fc0f0ab5]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_aceb626928a639772c73d9769e3173c0]
=======
    [dbt_test__audit.testview_6b4c197b543b4ba6c07e8d73fc0f0ab5]
>>>>>>> origin/dev
  ;')