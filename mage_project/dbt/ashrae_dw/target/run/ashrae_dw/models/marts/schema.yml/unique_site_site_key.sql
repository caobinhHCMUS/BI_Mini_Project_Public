
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_6221a43d5d75ed4d0ec4ee171b496851]
=======
    [dbt_test__audit.testview_150aa38c709de7e6a1088ff4223ac0d4]
>>>>>>> origin/dev
   as 
    
    

select
    site_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_site"
where site_key is not null
group by site_key
having count(*) > 1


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
    [dbt_test__audit.testview_6221a43d5d75ed4d0ec4ee171b496851]
=======
    [dbt_test__audit.testview_150aa38c709de7e6a1088ff4223ac0d4]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_6221a43d5d75ed4d0ec4ee171b496851]
=======
    [dbt_test__audit.testview_150aa38c709de7e6a1088ff4223ac0d4]
>>>>>>> origin/dev
  ;')