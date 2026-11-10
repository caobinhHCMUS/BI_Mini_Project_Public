
    
    

select
    temp_band_key as unique_field,
    count(*) as n_records

from "bi_warehouse"."dds"."dim_temperature_band"
where temp_band_key is not null
group by temp_band_key
having count(*) > 1


