{{ config(materialized = 'table') }}

-- Order-level fact table: the starting point for almost every question about sales, delivery and reviews.
select
    order_id,
    customer_unique_id,
    customer_state,
    customer_region,
    order_status,
    is_valid_order,
    purchased_at,
    purchase_month,
    cast(purchased_at as date)  as purchase_date,
    delivered_at,
    estimated_delivery_at,
    item_count,
    seller_count,
    items_value,
    freight_value,
    order_value,
    {{ safe_divide('freight_value', 'order_value') }}  as freight_share,
    main_category,
    amount_paid,
    main_payment_type,
    max_installments,
    used_voucher,
    review_score,
    has_review_comment,
    days_to_deliver,
    days_vs_estimate,
    is_late,
    customer_order_number,
    customer_order_number = 1   as is_first_order
from {{ ref('int_orders_enriched') }}
