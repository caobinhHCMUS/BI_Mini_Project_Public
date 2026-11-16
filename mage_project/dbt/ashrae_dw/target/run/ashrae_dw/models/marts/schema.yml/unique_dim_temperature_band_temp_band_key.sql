
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_5f799e5d385bbef718391a84417cdbc7]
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

    [dbt_test__audit.testview_5f799e5d385bbef718391a84417cdbc7]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_5f799e5d385bbef718391a84417cdbc7]
  ;')