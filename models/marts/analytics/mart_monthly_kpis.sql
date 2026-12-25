-- Monthly business KPIs for a leadership dashboard. Valid orders only (not canceled or unavailable).
with orders as (
    select * from {{ ref('fct_orders') }}
    where is_valid_order
),

monthly as (
    select
        purchase_month,
        count(*)                                              as orders,
        count(distinct customer_unique_id)                    as customers,
        count(*) filter (where is_first_order)                as new_customers,
        sum(order_value)                                      as gmv,
        round(avg(order_value), 4)                                      as avg_order_value,
        round(avg(case when is_late then 1.0 else 0.0 end)
            filter (where delivered_at is not null), 4)       as late_delivery_rate,
        round(avg(days_to_deliver), 4)                                  as avg_days_to_deliver,
        round(avg(review_score), 4)                                     as avg_review_score
    from orders
    group by purchase_month
)

select
    *,
    -- Sep-Dec 2016 and Sep-Oct 2018 have only a handful of orders: leave them out of trend charts
    purchase_month between date '2017-01-01' and date '2018-08-01' as is_reliable_month,
    lag(gmv) over (order by purchase_month)                                   as gmv_prev_month,
    {{ safe_divide('gmv - lag(gmv) over (order by purchase_month)', 'lag(gmv) over (order by purchase_month)') }} as gmv_mom_growth,
    lag(gmv, 12) over (order by purchase_month)                               as gmv_same_month_last_year,
    {{ safe_divide('gmv - lag(gmv, 12) over (order by purchase_month)', 'lag(gmv, 12) over (order by purchase_month)') }} as gmv_yoy_growth
from monthly
order by purchase_month
