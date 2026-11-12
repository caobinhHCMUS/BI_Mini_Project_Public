{% macro dq_rule(domain, rule) -%}
  {{ return(var('dq_rules')[domain][rule] | int) }}
{%- endmacro %}
