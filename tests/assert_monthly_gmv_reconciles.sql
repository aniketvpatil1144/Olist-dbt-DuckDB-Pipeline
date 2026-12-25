-- The monthly mart must add up to exactly the same GMV as the order fact table.
with mart as (
    select sum(gmv) as total from {{ ref('mart_monthly_kpis') }}
),

fact as (
    select sum(order_value) as total from {{ ref('fct_orders') }} where is_valid_order
)

select mart.total as mart_total, fact.total as fact_total
from mart, fact
where abs(mart.total - fact.total) > 0.01
