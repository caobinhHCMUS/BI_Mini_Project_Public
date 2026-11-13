
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_cf5ea116564bd476420cb9d44c316213]
   as 
    
    

select
    building_id as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_building"
where building_id is not null
group by building_id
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

    [dbt_test__audit.testview_cf5ea116564bd476420cb9d44c316213]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_cf5ea116564bd476420cb9d44c316213]
  ;')