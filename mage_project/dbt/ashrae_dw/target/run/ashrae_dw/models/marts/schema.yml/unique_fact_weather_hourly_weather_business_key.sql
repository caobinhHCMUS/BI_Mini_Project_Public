
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_39f8236bdc661a7928fc745cab07a359]
=======
    [dbt_test__audit.testview_3d11d2fe3a3a40237d5cd4589c11e6ad]
>>>>>>> origin/dev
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

<<<<<<< HEAD
    [dbt_test__audit.testview_39f8236bdc661a7928fc745cab07a359]
=======
    [dbt_test__audit.testview_3d11d2fe3a3a40237d5cd4589c11e6ad]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_39f8236bdc661a7928fc745cab07a359]
=======
    [dbt_test__audit.testview_3d11d2fe3a3a40237d5cd4589c11e6ad]
>>>>>>> origin/dev
  ;')