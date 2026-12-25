{% test row_count_between(model, min_rows, max_rows) %}
-- Fails if the table is empty or suddenly much bigger than expected (a broken join).
select count(*) as row_count
from {{ model }}
having count(*) < {{ min_rows }} or count(*) > {{ max_rows }}
{% endtest %}
