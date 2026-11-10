
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_c42f63303b69327ce6e815e029ad6b34]
   as 
    
    



select building_key
from "bi_warehouse"."dds"."dim_building"
where building_key is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_c42f63303b69327ce6e815e029ad6b34]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_c42f63303b69327ce6e815e029ad6b34]
  ;')