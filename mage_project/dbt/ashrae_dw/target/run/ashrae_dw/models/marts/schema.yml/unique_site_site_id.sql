
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_659757eac8b196046d3324a72ab47be4]
   as 
    
    

select
    site_id as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_site"
where site_id is not null
group by site_id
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

    [dbt_test__audit.testview_659757eac8b196046d3324a72ab47be4]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_659757eac8b196046d3324a72ab47be4]
  ;')