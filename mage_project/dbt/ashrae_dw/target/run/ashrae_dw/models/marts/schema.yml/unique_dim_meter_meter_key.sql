
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_97d263594b60d24111e657c34dbf6c2c]
=======
    [dbt_test__audit.testview_9afd9124d401d7ad4c1994e118b5bdcc]
>>>>>>> origin/dev
   as 
    
    

select
    meter_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_meter"
where meter_key is not null
group by meter_key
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
    [dbt_test__audit.testview_97d263594b60d24111e657c34dbf6c2c]
=======
    [dbt_test__audit.testview_9afd9124d401d7ad4c1994e118b5bdcc]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_97d263594b60d24111e657c34dbf6c2c]
=======
    [dbt_test__audit.testview_9afd9124d401d7ad4c1994e118b5bdcc]
>>>>>>> origin/dev
  ;')