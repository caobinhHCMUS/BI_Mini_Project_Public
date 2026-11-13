
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_358ac04045d6573af831b2f7f15bc845]
   as 
    
    

select
    hour_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_hour"
where hour_key is not null
group by hour_key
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

    [dbt_test__audit.testview_358ac04045d6573af831b2f7f15bc845]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_358ac04045d6573af831b2f7f15bc845]
  ;')