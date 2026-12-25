{% test is_positive(model, column_name, allow_zero=false) %}
-- Fails for any row where the column is negative (or zero, unless allow_zero is true).
select {{ column_name }}
from {{ model }}
where {{ column_name }} {% if allow_zero %}< 0{% else %}<= 0{% endif %}
{% endtest %}
