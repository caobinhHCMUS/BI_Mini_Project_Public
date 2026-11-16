
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_7276a72475bfe095684814b6498c179a]
   as 
    
    

select
    site_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_site"
where site_key is not null
group by site_key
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

    [dbt_test__audit.testview_7276a72475bfe095684814b6498c179a]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_7276a72475bfe095684814b6498c179a]
  ;')