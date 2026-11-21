
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_d9f2dd2c33e76cf233943e14158461aa]
=======
    [dbt_test__audit.testview_e426ef74add02651de34d51a94336e0e]
>>>>>>> origin/dev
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

<<<<<<< HEAD
    [dbt_test__audit.testview_d9f2dd2c33e76cf233943e14158461aa]
=======
    [dbt_test__audit.testview_e426ef74add02651de34d51a94336e0e]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_d9f2dd2c33e76cf233943e14158461aa]
=======
    [dbt_test__audit.testview_e426ef74add02651de34d51a94336e0e]
>>>>>>> origin/dev
  ;')