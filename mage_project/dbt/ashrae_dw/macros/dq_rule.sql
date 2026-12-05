{% macro dq_validate_source(source_table) %}
    {% if source_table not in ['stg_building', 'stg_train', 'stg_weather'] %}
        {{ exceptions.raise_compiler_error('Unknown DQ source table: ' ~ source_table) }}
    {% endif %}
{% endmacro %}

{% macro dq_identifier(column_name, source_table) %}
    {% if column_name is not string or not column_name.isidentifier() %}
        {{ exceptions.raise_compiler_error('Invalid DQ column ' ~ column_name ~ ' for ' ~ source_table) }}
    {% endif %}
    {{ return('[' ~ column_name ~ ']') }}
{% endmacro %}

{% macro dq_active_rules(source_table) %}
    {% do dq_validate_source(source_table) %}
    {% if not execute %}
        {{ return([]) }}
    {% endif %}
    {% set result = run_query("select rule_id, rule_type, column_name, parameters_json, error_code from control.dq_rule where source_table = '" ~ source_table ~ "' and is_active = 1 order by priority, rule_id") %}
    {% if result is none or result.rows | length == 0 %}
        {{ exceptions.raise_compiler_error('No active DQ rules for ' ~ source_table) }}
    {% endif %}
    {% set rules = [] %}
    {% for row in result.rows %}
        {% set parameters = fromjson(row['parameters_json']) if row['parameters_json'] else {} %}
        {% if parameters is not mapping %}
            {{ exceptions.raise_compiler_error('DQ parameters must be a JSON object for rule ' ~ row['rule_id']) }}
        {% endif %}
        {% do rules.append({
            'rule_id': row['rule_id'] | int,
            'rule_type': row['rule_type'],
            'column_name': row['column_name'],
            'parameters': parameters,
            'error_code': row['error_code']
        }) %}
    {% endfor %}
    {{ return(rules) }}
{% endmacro %}

{% macro dq_numeric_parameter(rule, key) %}
    {% set value = rule['parameters'].get(key) %}
    {% if value is not number %}
        {{ exceptions.raise_compiler_error('DQ rule ' ~ rule['rule_id'] ~ ' needs numeric parameter ' ~ key) }}
    {% endif %}
    {{ return(value) }}
{% endmacro %}

{% macro dq_rank_columns(source_table, source_alias) %}
    {% set columns = [] %}
    {% for rule in dq_active_rules(source_table) if rule['rule_type'] == 'UNIQUE_KEY' %}
        {% set keys = rule['parameters'].get('columns') %}
        {% if keys is not sequence or keys is string or keys | length == 0 %}
            {{ exceptions.raise_compiler_error('DQ UNIQUE_KEY rule ' ~ rule['rule_id'] ~ ' needs columns') }}
        {% endif %}
        {% set quoted = [] %}
        {% for key in keys %}
            {% do quoted.append(source_alias ~ '.' ~ dq_identifier(key, source_table)) %}
        {% endfor %}
        {% set partition = quoted | join(', ') %}
        {% do columns.append('row_number() over (partition by ' ~ partition ~ ' order by ' ~ partition ~ ') as dq_rank_' ~ rule['rule_id']) %}
    {% endfor %}
    {{ return(columns | join(',\n        ')) }}
{% endmacro %}

{% macro dq_rule_condition(rule, source_table, source_alias) %}
    {% set rule_type = rule['rule_type'] %}
    {% set column_name = rule['column_name'] %}
    {% set parameters = rule['parameters'] %}
    {% if rule_type in ['NOT_NULL', 'MIN_VALUE', 'MAX_VALUE', 'BETWEEN', 'REFERENCE_EXISTS'] %}
        {% set column = source_alias ~ '.' ~ dq_identifier(column_name, source_table) %}
    {% endif %}
    {% if rule_type == 'NOT_NULL' %}
        {{ return(column ~ ' is null') }}
    {% elif rule_type == 'MIN_VALUE' %}
        {{ return(column ~ ' < ' ~ dq_numeric_parameter(rule, 'min')) }}
    {% elif rule_type == 'MAX_VALUE' %}
        {{ return(column ~ ' > ' ~ dq_numeric_parameter(rule, 'max')) }}
    {% elif rule_type == 'BETWEEN' %}
        {{ return(column ~ ' not between ' ~ dq_numeric_parameter(rule, 'min') ~ ' and ' ~ dq_numeric_parameter(rule, 'max')) }}
    {% elif rule_type == 'UNIQUE_KEY' %}
        {{ return(source_alias ~ '.dq_rank_' ~ rule['rule_id'] ~ ' > 1') }}
    {% elif rule_type == 'REFERENCE_EXISTS' %}
        {% set model = parameters.get('model') %}
        {% if model != 'stg_building' or source_table == 'stg_building' %}
            {{ exceptions.raise_compiler_error('Unsupported DQ reference model for rule ' ~ rule['rule_id']) }}
        {% endif %}
        {% set reference_column = dq_identifier(parameters.get('reference_column'), model) %}
        {{ return('not exists (select 1 from ' ~ ref(model) ~ ' as dq_ref where dq_ref.' ~ reference_column ~ ' = ' ~ column ~ ')') }}
    {% else %}
        {{ exceptions.raise_compiler_error('Unsupported DQ rule type: ' ~ rule_type) }}
    {% endif %}
{% endmacro %}

{% macro dq_first_match(source_table, source_alias) %}
    {% if not execute %}
        {{ return({'error_code': 'cast(null as varchar(100))', 'rule_id': 'cast(null as bigint)'}) }}
    {% endif %}
    {% set error_cases = [] %}
    {% set rule_id_cases = [] %}
    {% for rule in dq_active_rules(source_table) %}
        {% set condition = dq_rule_condition(rule, source_table, source_alias) %}
        {% set error_code = rule['error_code'] | replace("'", "''") %}
        {% do error_cases.append('when ' ~ condition ~ " then '" ~ error_code ~ "'") %}
        {% do rule_id_cases.append('when ' ~ condition ~ ' then ' ~ rule['rule_id']) %}
    {% endfor %}
    {{ return({
        'error_code': 'case\n        ' ~ error_cases | join('\n        ') ~ '\n        else cast(null as varchar(100)) end',
        'rule_id': 'case\n        ' ~ rule_id_cases | join('\n        ') ~ '\n        else cast(null as bigint) end'
    }) }}
{% endmacro %}

{% macro dq_first_error(source_table, source_alias) %}
    {{ return(dq_first_match(source_table, source_alias)['error_code']) }}
{% endmacro %}
