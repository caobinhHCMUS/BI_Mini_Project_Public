
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_f863cf7e1678033ce202ef3841a7cc3c]
=======
    [dbt_test__audit.testview_660b48da0b48dbf30ea1917de36824c3]
>>>>>>> origin/dev
   as 
    
    

select
    meter_code as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_meter"
where meter_code is not null
group by meter_code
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
    [dbt_test__audit.testview_f863cf7e1678033ce202ef3841a7cc3c]
=======
    [dbt_test__audit.testview_660b48da0b48dbf30ea1917de36824c3]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_f863cf7e1678033ce202ef3841a7cc3c]
=======
    [dbt_test__audit.testview_660b48da0b48dbf30ea1917de36824c3]
>>>>>>> origin/dev
  ;')