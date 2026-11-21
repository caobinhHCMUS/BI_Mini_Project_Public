
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_1480a087743d343c1ad363bf2706074b]
   as 
    
    

with all_values as (

    select
        meter_code as value_field,
        count(*) as n_records

    from "bi_warehouse"."dds"."dim_meter"
    group by meter_code

)

select *
from all_values
where value_field not in (
    ''0'',''1'',''2'',''3''
)


;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

    [dbt_test__audit.testview_1480a087743d343c1ad363bf2706074b]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_1480a087743d343c1ad363bf2706074b]
  ;')