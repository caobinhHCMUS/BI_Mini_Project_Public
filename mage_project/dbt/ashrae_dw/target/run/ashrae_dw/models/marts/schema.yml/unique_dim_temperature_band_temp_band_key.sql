
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_6f94722cda7c570cec1859ae9ecac55f]
=======
    [dbt_test__audit.testview_90e25fde59e6694033d5da65a910db74]
>>>>>>> origin/dev
   as 
    
    

select
    temp_band_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_temperature_band"
where temp_band_key is not null
group by temp_band_key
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
    [dbt_test__audit.testview_6f94722cda7c570cec1859ae9ecac55f]
=======
    [dbt_test__audit.testview_90e25fde59e6694033d5da65a910db74]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_6f94722cda7c570cec1859ae9ecac55f]
=======
    [dbt_test__audit.testview_90e25fde59e6694033d5da65a910db74]
>>>>>>> origin/dev
  ;')