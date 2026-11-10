
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

    [dbt_test__audit.testview_b01b2db903c1d800c0cdb51ad9d3a85c]
   as 
    
    

select
    weather_business_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."fact_weather_hourly"
where weather_business_key is not null
group by weather_business_key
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

    [dbt_test__audit.testview_b01b2db903c1d800c0cdb51ad9d3a85c]
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

    [dbt_test__audit.testview_b01b2db903c1d800c0cdb51ad9d3a85c]
  ;')