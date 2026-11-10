USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."dim_temperature_band__dbt_tmp" as select temp_band_key, band_label, lower_c, upper_c
from (values
    (0, ''Unknown'', cast(null as float), cast(null as float)),
    (1, ''Below 15C'', cast(null as float), cast(15 as float)),
    (2, ''15C to below 25C'', cast(15 as float), cast(25 as float)),
    (3, ''25C to below 35C'', cast(25 as float), cast(35 as float)),
    (4, ''35C and above'', cast(35 as float), cast(null as float))
) as bands(temp_band_key, band_label, lower_c, upper_c);
    ')

