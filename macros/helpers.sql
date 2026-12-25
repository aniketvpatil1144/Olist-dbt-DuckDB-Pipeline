{# Divide without a divide-by-zero error: returns null when the denominator is 0 or null. #}
{% macro safe_divide(numerator, denominator) -%}
    ({{ numerator }}) / nullif(({{ denominator }}), 0)
{%- endmacro %}

{# Days between two timestamps, as a whole number. #}
{% macro days_between(start_ts, end_ts) -%}
    date_diff('day', cast({{ start_ts }} as date), cast({{ end_ts }} as date))
{%- endmacro %}

{# Read one raw Olist CSV as text columns, so every type cast happens in staging, in one visible place. #}
{% macro raw_csv(file_name) -%}
    read_csv('{{ var("raw_data_path") }}/{{ file_name }}.csv', header = true, all_varchar = true, quote = '"', escape = '"')
{%- endmacro %}
