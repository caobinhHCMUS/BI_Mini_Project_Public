
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_44ce4bac3d639090b102e4bd4a3fa36e]
=======
    [dbt_test__audit.testview_bfdf0bf62189fee21cffb813332b009f]
>>>>>>> origin/dev
   as 
    
    

with child as (
    select meter_key as from_field
    from "bi_warehouse"."dds"."fact_energy_hourly"
    where meter_key is not null
),

parent as (
    select meter_key as to_field
    from "bi_warehouse"."dds"."dim_meter"
)

select
    from_field

from child
left join parent
    on child.from_field = parent.to_field

where parent.to_field is null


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
    [dbt_test__audit.testview_44ce4bac3d639090b102e4bd4a3fa36e]
=======
    [dbt_test__audit.testview_bfdf0bf62189fee21cffb813332b009f]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_44ce4bac3d639090b102e4bd4a3fa36e]
=======
    [dbt_test__audit.testview_bfdf0bf62189fee21cffb813332b009f]
>>>>>>> origin/dev
  ;')