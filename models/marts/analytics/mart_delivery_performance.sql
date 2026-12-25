-- Delivery speed, lateness and review score by customer state, for the logistics team.
with delivered as (
    select * from {{ ref('fct_orders') }}
    where order_status = 'delivered' and delivered_at is not null
)

select
    customer_state,
    customer_region,
    count(*)                                                        as delivered_orders,
    round(avg(days_to_deliver), 4)                                            as avg_days_to_deliver,
    round(quantile_cont(days_to_deliver, 0.9), 4)                             as p90_days_to_deliver,
    round(avg(case when is_late then 1.0 else 0.0 end), 4)                    as late_rate,
    round(avg(review_score) filter (where not is_late), 4)                    as avg_review_on_time,
    round(avg(review_score) filter (where is_late), 4)                        as avg_review_late,
    round(avg(freight_share), 4)                                              as avg_freight_share
from delivered
group by customer_state, customer_region
order by delivered_orders desc
