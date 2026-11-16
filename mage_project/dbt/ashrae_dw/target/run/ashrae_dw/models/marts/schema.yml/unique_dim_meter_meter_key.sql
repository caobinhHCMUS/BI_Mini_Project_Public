
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_b3293410ccc41a11989ea1d4c289a74f]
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

    [dbt_test__audit.testview_b3293410ccc41a11989ea1d4c289a74f]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_b3293410ccc41a11989ea1d4c289a74f]
  ;')