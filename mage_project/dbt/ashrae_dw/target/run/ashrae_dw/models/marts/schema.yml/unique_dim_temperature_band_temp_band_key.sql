
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_0bc4d8297fba4b7e57a5f6881881a31f]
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

    [dbt_test__audit.testview_0bc4d8297fba4b7e57a5f6881881a31f]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_0bc4d8297fba4b7e57a5f6881881a31f]
  ;')