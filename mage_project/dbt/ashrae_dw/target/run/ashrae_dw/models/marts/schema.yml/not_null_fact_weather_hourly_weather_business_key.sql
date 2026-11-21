
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_c237969706351badc262e911dbc3a4bd]
=======
    [dbt_test__audit.testview_6b7d30dd88e988d7288d49825cf8c230]
>>>>>>> origin/dev
   as 
    
    



select weather_business_key
from "bi_warehouse"."dds"."fact_weather_hourly"
where weather_business_key is null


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
    [dbt_test__audit.testview_c237969706351badc262e911dbc3a4bd]
=======
    [dbt_test__audit.testview_6b7d30dd88e988d7288d49825cf8c230]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_c237969706351badc262e911dbc3a4bd]
=======
    [dbt_test__audit.testview_6b7d30dd88e988d7288d49825cf8c230]
>>>>>>> origin/dev
  ;')