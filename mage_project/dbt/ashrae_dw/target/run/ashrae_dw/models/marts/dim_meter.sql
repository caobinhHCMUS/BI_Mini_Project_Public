USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."dim_meter__dbt_tmp" as select meter_key, meter_code, meter_name, raw_unit_rule
from (values
    (1, 0, ''Electricity'', ''kWh except site 0 uses kBTU''),
    (2, 1, ''Chilled water'', ''Raw unit requires conversion''),
    (3, 2, ''Steam'', ''Raw unit requires conversion''),
    (4, 3, ''Hot water'', ''Raw unit requires conversion'')
) as meters(meter_key, meter_code, meter_name, raw_unit_rule);
    ')

