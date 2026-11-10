USE [bi_warehouse];
    
    

    

    
    USE [bi_warehouse];
    EXEC('
        create view "dds"."dim_date__dbt_tmp" as with dates as (
    select cast(reading_timestamp as date) as full_date from "bi_warehouse"."dw_stage"."stg_train"
    union
    select cast(observation_timestamp as date) from "bi_warehouse"."dw_stage"."stg_weather"
)
select
    cast(convert(char(8), full_date, 112) as int) as date_key,
    full_date,
    datepart(day, full_date) as day_of_month,
    datepart(month, full_date) as month_number,
    datepart(quarter, full_date) as quarter_number,
    datepart(year, full_date) as year_number,
    datepart(weekday, full_date) as day_of_week,
    datename(weekday, full_date) as day_name
from dates
where full_date is not null;
    ')

