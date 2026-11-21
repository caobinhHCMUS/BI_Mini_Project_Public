
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_93aca10c0791af816bf6b0328321b7cc]
=======
    [dbt_test__audit.testview_e7263235363a39b88be1ae260edc0785]
>>>>>>> origin/dev
   as select energy_business_key, count(*) as occurrences
from "bi_warehouse"."dds"."fact_energy_hourly"
group by energy_business_key
having count(*) > 1;')
  select
    count(*) as failures,
    case when count(*) != 0
      then 'true' else 'false' end as should_warn,
    case when count(*) != 0
      then 'true' else 'false' end as should_error
  from (
    select  * from 

<<<<<<< HEAD
    [dbt_test__audit.testview_93aca10c0791af816bf6b0328321b7cc]
=======
    [dbt_test__audit.testview_e7263235363a39b88be1ae260edc0785]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_93aca10c0791af816bf6b0328321b7cc]
=======
    [dbt_test__audit.testview_e7263235363a39b88be1ae260edc0785]
>>>>>>> origin/dev
  ;')