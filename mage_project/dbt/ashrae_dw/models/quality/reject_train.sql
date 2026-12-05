-- depends_on: {{ ref('stg_building') }}
{% set rank_columns = dq_rank_columns('stg_train', 'raw') %}
{% set match = dq_first_match('stg_train', 'ranked') %}
with ranked as (
    select raw.*{% if rank_columns %},
        {{ rank_columns }}{% endif %}
    from {{ source('stage', 'stg_train') }} as raw
), checked as (
    select ranked.*,
        {{ match['error_code'] }} as dq_error_code,
        {{ match['rule_id'] }} as dq_rule_id
    from ranked
)
select
    cast(building_id as nvarchar(100)) as building_id_raw,
    cast(meter as nvarchar(100)) as meter_raw,
    cast([timestamp] as nvarchar(100)) as timestamp_raw,
    cast(meter_reading as nvarchar(100)) as meter_reading_raw,
    dq_rule_id as rule_id,
    dq_error_code as error_code,
    dq_error_code as reject_reason,
    sysutcdatetime() as rejected_at
from checked
where dq_error_code is not null
