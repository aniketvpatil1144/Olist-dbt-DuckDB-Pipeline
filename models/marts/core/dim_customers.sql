-- One row per real person (customer_unique_id), with their whole history on the marketplace.
with valid_orders as (
    select * from {{ ref('fct_orders') }}
    where is_valid_order
),

latest_location as (
    select
        customer_unique_id,
        arg_max(customer_state, purchased_at)   as state_code,
        arg_max(customer_region, purchased_at)  as region
    from valid_orders
    group by customer_unique_id
)

select
    valid_orders.customer_unique_id,
    latest_location.state_code,
    latest_location.region,
    min(valid_orders.purchased_at)                         as first_order_at,
    max(valid_orders.purchased_at)                         as last_order_at,
    count(*)                                               as order_count,
    count(*) > 1                                           as is_repeat_customer,
    sum(valid_orders.order_value)                          as lifetime_value,
    avg(valid_orders.order_value)                          as avg_order_value,
    avg(valid_orders.review_score)                         as avg_review_score,
    arg_min(valid_orders.main_category, valid_orders.purchased_at)  as first_order_category
from valid_orders
inner join latest_location
    on valid_orders.customer_unique_id = latest_location.customer_unique_id
group by 1, 2, 3
