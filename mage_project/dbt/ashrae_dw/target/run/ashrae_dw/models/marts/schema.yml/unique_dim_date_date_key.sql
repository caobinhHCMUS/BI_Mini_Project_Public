
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_dedcfd8243ee456291db7b4b246ce981]
=======
    [dbt_test__audit.testview_36ff2b1a714a329b9ab48c18cdcd2534]
>>>>>>> origin/dev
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

<<<<<<< HEAD
    [dbt_test__audit.testview_dedcfd8243ee456291db7b4b246ce981]
=======
    [dbt_test__audit.testview_36ff2b1a714a329b9ab48c18cdcd2534]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_dedcfd8243ee456291db7b4b246ce981]
=======
    [dbt_test__audit.testview_36ff2b1a714a329b9ab48c18cdcd2534]
>>>>>>> origin/dev
  ;')