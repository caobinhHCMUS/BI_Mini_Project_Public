
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_c1dfc5b488478aa1dec3095d444964b1]
   as 
    
    

select
    meter_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_meter"
where meter_key is not null
group by meter_key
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

    [dbt_test__audit.testview_c1dfc5b488478aa1dec3095d444964b1]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_c1dfc5b488478aa1dec3095d444964b1]
  ;')