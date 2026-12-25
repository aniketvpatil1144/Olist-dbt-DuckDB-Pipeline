-- The central order model: one row per order with the customer, basket, payment, delivery and review joined on.
with orders as (
    select * from {{ ref('stg_olist__orders') }}
),

customers as (
    select * from {{ ref('stg_olist__customers') }}
),

regions as (
    select * from {{ ref('brazil_state_regions') }}
),

items as (
    select
        order_id,
        count(*)                      as item_count,
        count(distinct seller_id)     as seller_count,
        sum(item_price)               as items_value,
        sum(freight_value)            as freight_value,
        sum(item_total)               as order_value,
        -- the category that brought most of the money in this order
        arg_max(category, item_price) as main_category
    from {{ ref('int_order_items_enriched') }}
    group by order_id
),

payments as (
    select * from {{ ref('int_order_payments_summarised') }}
),

reviews as (
    select * from {{ ref('stg_olist__reviews') }}
),

joined as (
    select
        orders.order_id,
        orders.customer_id,
        customers.customer_unique_id,
        customers.state_code                                       as customer_state,
        regions.region                                             as customer_region,
        orders.order_status,
        orders.order_status not in ('canceled', 'unavailable')    as is_valid_order,
        orders.purchased_at,
        cast(date_trunc('month', orders.purchased_at) as date)    as purchase_month,
        orders.approved_at,
        orders.shipped_at,
        orders.delivered_at,
        orders.estimated_delivery_at,

        coalesce(items.item_count, 0)                              as item_count,
        coalesce(items.seller_count, 0)                            as seller_count,
        coalesce(items.items_value, 0)                             as items_value,
        coalesce(items.freight_value, 0)                           as freight_value,
        coalesce(items.order_value, 0)                             as order_value,
        items.main_category,

        payments.amount_paid,
        payments.main_payment_type,
        payments.max_installments,
        coalesce(payments.used_voucher, false)                     as used_voucher,

        reviews.review_score,
        coalesce(reviews.has_comment, false)                       as has_review_comment,

        {{ days_between('orders.purchased_at', 'orders.delivered_at') }}            as days_to_deliver,
        {{ days_between('orders.estimated_delivery_at', 'orders.delivered_at') }}   as days_vs_estimate,
        case
            when orders.delivered_at is null then null
            when cast(orders.delivered_at as date) > cast(orders.estimated_delivery_at as date) then true
            else false
        end                                                        as is_late
    from orders
    left join customers on orders.customer_id = customers.customer_id
    left join regions   on customers.state_code = regions.state_code
    left join items     on orders.order_id = items.order_id
    left join payments  on orders.order_id = payments.order_id
    left join reviews   on orders.order_id = reviews.order_id
)

select
    *,
    -- 1 for a person's first order, 2 for their second, and so on (valid orders only)
    case when is_valid_order then
        row_number() over (
            partition by customer_unique_id, is_valid_order
            order by purchased_at, order_id
        )
    end as customer_order_number
from joined
