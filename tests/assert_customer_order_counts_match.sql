-- The order count in dim_customers must match the number of valid orders in fct_orders.
select count(*) from (
    select customer_unique_id, count(*) as n from {{ ref('fct_orders') }} where is_valid_order group by 1
) f
full outer join {{ ref('dim_customers') }} d using (customer_unique_id)
where f.n is distinct from d.order_count
having count(*) > 0
