
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_09f98d1e9f932380aefb1de3ff9aac8f]
   as 
    
    

select
    date_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_date"
where date_key is not null
group by date_key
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

    [dbt_test__audit.testview_09f98d1e9f932380aefb1de3ff9aac8f]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_09f98d1e9f932380aefb1de3ff9aac8f]
  ;')