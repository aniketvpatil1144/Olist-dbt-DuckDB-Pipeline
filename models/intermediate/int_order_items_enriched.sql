-- Each order item with its product category and the seller's location.
with items as (
    select * from {{ ref('stg_olist__order_items') }}
),

products as (
    select * from {{ ref('stg_olist__products') }}
),

sellers as (
    select * from {{ ref('stg_olist__sellers') }}
),

regions as (
    select * from {{ ref('brazil_state_regions') }}
)

select
    items.order_item_key,
    items.order_id,
    items.item_number,
    items.product_id,
    products.category,
    items.seller_id,
    sellers.state_code                       as seller_state,
    regions.region                           as seller_region,
    items.shipping_limit_at,
    items.item_price,
    items.freight_value,
    items.item_price + items.freight_value   as item_total
from items
left join products on items.product_id = products.product_id
left join sellers  on items.seller_id = sellers.seller_id
left join regions  on sellers.state_code = regions.state_code
