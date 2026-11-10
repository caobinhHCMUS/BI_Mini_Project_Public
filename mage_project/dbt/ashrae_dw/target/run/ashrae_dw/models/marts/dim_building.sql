USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."dim_building__dbt_tmp" as select
    convert(varchar(64), hashbytes(''SHA2_256'', concat(''BUILDING|'', building_id)), 2) as building_key,
    b.building_id,
    s.site_key,
    b.primary_use,
    b.square_feet,
    b.year_built,
    b.floor_count,
    case
        when b.year_built is null then ''Unknown''
        when b.year_built < 1960 then ''Before 1960''
        when b.year_built < 1980 then ''1960-1979''
        when b.year_built < 2000 then ''1980-1999''
        else ''2000 and later''
    end as age_group,
    case when b.square_feet < 25000 then ''Small'' when b.square_feet < 100000 then ''Medium'' else ''Large'' end as size_group,
    case when b.floor_count is null or b.floor_count < 1 then ''Unknown''
         when b.floor_count <= 3 then ''1-3'' when b.floor_count <= 10 then ''4-10'' else ''Over 10'' end as floor_group,
    case when b.floor_count is null or b.floor_count < 1 then 1 else 0 end as floor_count_missing
from "bi_warehouse"."dw_stage"."stg_building" b
join "bi_warehouse"."dds"."dim_site" s on b.site_id = s.site_id;
    ')

