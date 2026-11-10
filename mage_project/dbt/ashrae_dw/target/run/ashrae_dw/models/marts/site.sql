USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."dim_site__dbt_tmp" as 

with sites as (
    select site_id from "bi_warehouse"."dw_stage"."stg_building"
    union
    select site_id from "bi_warehouse"."dw_stage"."stg_weather"
)
select
    convert(varchar(64), hashbytes(''SHA2_256'', concat(''SITE|'', site_id)), 2) as site_key,
    site_id
from sites;
    ')

