
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_eacfa74215dc5a7f704e73edc99ffad2]
=======
    [dbt_test__audit.testview_a84f89fe7f9d8340b67589c3982a1e1c]
>>>>>>> origin/dev
   as 
    
    

select
    energy_business_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."fact_energy_hourly"
where energy_business_key is not null
group by energy_business_key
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
    [dbt_test__audit.testview_eacfa74215dc5a7f704e73edc99ffad2]
=======
    [dbt_test__audit.testview_a84f89fe7f9d8340b67589c3982a1e1c]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_eacfa74215dc5a7f704e73edc99ffad2]
=======
    [dbt_test__audit.testview_a84f89fe7f9d8340b67589c3982a1e1c]
>>>>>>> origin/dev
  ;')