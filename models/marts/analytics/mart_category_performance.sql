-- Category revenue, share and Pareto rank.
with items as (
    select * from {{ ref('fct_order_items') }}
    where is_valid_order
),

by_category as (
    select
        category,
        count(distinct order_id)  as orders,
        count(*)                  as items_sold,
        sum(item_price)           as revenue,
        round(avg(item_price), 4)           as avg_item_price,
        round(avg(freight_value), 4)        as avg_freight
    from items
    group by category
)

select
    *,
    round(revenue / sum(revenue) over (), 4)                                                         as revenue_share,
    round(sum(revenue) over (order by revenue desc rows unbounded preceding) / sum(revenue) over (), 4) as cumulative_share,
    rank() over (order by revenue desc)                                                    as revenue_rank
from by_category
order by revenue desc
