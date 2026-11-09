{{ config(alias='dim_site') }}

with sites as (
    select site_id from {{ ref('stg_building') }}
    union
    select site_id from {{ ref('stg_weather') }}
)
select
    convert(varchar(64), hashbytes('SHA2_256', concat('SITE|', site_id)), 2) as site_key,
    site_id
from sites
