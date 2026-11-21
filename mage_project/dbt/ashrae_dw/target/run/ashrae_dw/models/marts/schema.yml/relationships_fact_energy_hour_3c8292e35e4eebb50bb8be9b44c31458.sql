
  
  

  
  USE [bi_warehouse];
  EXEC('create view 

<<<<<<< HEAD
    [dbt_test__audit.testview_8ca19b968a4d190ce0a272ae343387dd]
=======
    [dbt_test__audit.testview_1a843be3d8edad6388db6600599c4407]
>>>>>>> origin/dev
   as 
    
    

with child as (
    select building_key as from_field
    from "bi_warehouse"."dds"."fact_energy_hourly"
    where building_key is not null
),

parent as (
    select building_key as to_field
    from "bi_warehouse"."dds"."dim_building"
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
    [dbt_test__audit.testview_8ca19b968a4d190ce0a272ae343387dd]
=======
    [dbt_test__audit.testview_1a843be3d8edad6388db6600599c4407]
>>>>>>> origin/dev
  
  ) dbt_internal_test;

  USE [bi_warehouse];
  EXEC('drop view 

<<<<<<< HEAD
    [dbt_test__audit.testview_8ca19b968a4d190ce0a272ae343387dd]
=======
    [dbt_test__audit.testview_1a843be3d8edad6388db6600599c4407]
>>>>>>> origin/dev
  ;')