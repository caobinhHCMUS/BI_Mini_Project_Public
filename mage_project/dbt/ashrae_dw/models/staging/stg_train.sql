with ranked as (
    select
        try_convert(bigint, building_id) as building_id,
        try_convert(int, meter) as meter_code,
        try_convert(datetime2(0), [timestamp]) as reading_timestamp,
        try_convert(float, meter_reading) as meter_reading,
        row_number() over (
            partition by
                try_convert(bigint, building_id),
                try_convert(int, meter),
                try_convert(datetime2(0), [timestamp])
            order by try_convert(bigint, building_id)
        ) as row_number_in_key
    from {{ source('stage', 'stg_train') }}
)
select building_id, meter_code, reading_timestamp, meter_reading
from ranked
where building_id >= {{ dq_rule('train', 'building_id_min') }}
  and meter_code between {{ dq_rule('train', 'meter_code_min') }} and {{ dq_rule('train', 'meter_code_max') }}
  and reading_timestamp is not null
  and meter_reading >= {{ dq_rule('train', 'meter_reading_min') }}
  and row_number_in_key = 1
