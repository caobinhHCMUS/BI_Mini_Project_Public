
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_1bf9e7a273f21dad481d2ef2a411952b]
   as 
    
    

select
    building_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_building"
where building_key is not null
group by building_key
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

    [dbt_test__audit.testview_1bf9e7a273f21dad481d2ef2a411952b]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_1bf9e7a273f21dad481d2ef2a411952b]
  ;')