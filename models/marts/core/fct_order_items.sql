-- Item-level fact table, for category, product and seller analysis.
select
    items.order_item_key,
    items.order_id,
    orders.customer_unique_id,
    orders.purchase_date,
    orders.purchase_month,
    orders.is_valid_order,
    orders.customer_state,
    items.item_number,
    items.product_id,
    items.category,
    items.seller_id,
    items.seller_state,
    items.seller_region,
    items.item_price,
    items.freight_value,
    items.item_total
from {{ ref('int_order_items_enriched') }} as items
inner join {{ ref('fct_orders') }} as orders
    on items.order_id = orders.order_id
