-- One row per seller: size, speed, lateness and reviews, with a simple tier for account managers.
with items as (
    select * from {{ ref('fct_order_items') }}
    where is_valid_order
),

orders as (
    select order_id, is_late, review_score from {{ ref('fct_orders') }}
),

seller_orders as (
    select distinct items.seller_id, items.order_id, orders.is_late, orders.review_score
    from items
    inner join orders on items.order_id = orders.order_id
),

sales as (
    select seller_id, count(*) as items_sold, sum(item_price) as revenue, count(distinct category) as category_count
    from items
    group by seller_id
),

service as (
    select
        seller_id,
        count(*)                                                as orders,
        round(avg(case when is_late then 1.0 else 0.0 end), 4)            as late_rate,
        round(avg(review_score), 4)                                       as avg_review_score
    from seller_orders
    group by seller_id
)

select
    sellers.seller_id,
    sellers.state_code,
    sellers.region,
    service.orders,
    sales.items_sold,
    sales.revenue,
    sales.category_count,
    service.late_rate,
    service.avg_review_score,
    percent_rank() over (order by sales.revenue)  as revenue_percentile,
    case
        when service.orders < 10                                             then 'New / small'
        when service.avg_review_score >= 4.2 and service.late_rate <= 0.08  then 'Star'
        when service.avg_review_score < 3.5 or service.late_rate > 0.20     then 'At risk'
        else 'Core'
    end                                           as seller_tier
from {{ ref('dim_sellers') }} as sellers
inner join sales   on sellers.seller_id = sales.seller_id
inner join service on sellers.seller_id = service.seller_id
