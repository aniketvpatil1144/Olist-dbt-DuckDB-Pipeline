-- Every customer with valid orders has exactly one first order.
select customer_unique_id, count(*) as first_orders
from {{ ref('fct_orders') }}
where is_first_order
group by customer_unique_id
having count(*) <> 1
