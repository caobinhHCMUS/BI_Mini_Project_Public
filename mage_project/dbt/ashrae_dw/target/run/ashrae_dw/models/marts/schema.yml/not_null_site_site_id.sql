
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_74cb601078e94074f49e4c620fec6787]
   as 
    
    



select site_id
from "bi_warehouse"."dds"."dim_site"
where site_id is null


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_74cb601078e94074f49e4c620fec6787]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_74cb601078e94074f49e4c620fec6787]
  ;')