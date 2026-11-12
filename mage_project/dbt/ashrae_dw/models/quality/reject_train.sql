with ranked as (
    select *, row_number() over (
        partition by try_convert(bigint, building_id), try_convert(int, meter), try_convert(datetime2(0), [timestamp])
        order by building_id
    ) as row_number_in_key
    from {{ source('stage', 'stg_train') }}
), raw_rejects as (
    select
        cast(building_id as nvarchar(100)) as building_id_raw,
        cast(meter as nvarchar(100)) as meter_raw,
        cast([timestamp] as nvarchar(100)) as timestamp_raw,
        cast(meter_reading as nvarchar(100)) as meter_reading_raw,
        case
            when try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < {{ dq_rule('train', 'building_id_min') }} then 'INVALID_BUILDING_ID'
            when try_convert(int, meter) is null or try_convert(int, meter) not between {{ dq_rule('train', 'meter_code_min') }} and {{ dq_rule('train', 'meter_code_max') }} then 'INVALID_METER_CODE'
            when try_convert(datetime2(0), [timestamp]) is null then 'INVALID_TIMESTAMP'
            when try_convert(float, meter_reading) is null or try_convert(float, meter_reading) < {{ dq_rule('train', 'meter_reading_min') }} then 'INVALID_METER_READING'
            when row_number_in_key > 1 then 'DUPLICATE_ENERGY_GRAIN'
        end as reject_reason
    from ranked
    where try_convert(bigint, building_id) is null or try_convert(bigint, building_id) < {{ dq_rule('train', 'building_id_min') }}
       or try_convert(int, meter) is null or try_convert(int, meter) not between {{ dq_rule('train', 'meter_code_min') }} and {{ dq_rule('train', 'meter_code_max') }}
       or try_convert(datetime2(0), [timestamp]) is null
       or try_convert(float, meter_reading) is null or try_convert(float, meter_reading) < {{ dq_rule('train', 'meter_reading_min') }}
       or row_number_in_key > 1
), missing_building as (
    select
        cast(t.building_id as nvarchar(100)) as building_id_raw,
        cast(t.meter_code as nvarchar(100)) as meter_raw,
        cast(t.reading_timestamp as nvarchar(100)) as timestamp_raw,
        cast(t.meter_reading as nvarchar(100)) as meter_reading_raw,
        'MISSING_DIM_BUILDING' as reject_reason
    from {{ ref('stg_train') }} t
    left join {{ ref('stg_building') }} b on t.building_id = b.building_id
    where b.building_id is null
)
select *, sysutcdatetime() as rejected_at from raw_rejects
union all
select *, sysutcdatetime() as rejected_at from missing_building
