with products as (
    select * from {{ source('olist', 'olist_products_dataset') }}
),

translation as (
    select * from {{ source('olist', 'product_category_name_translation') }}
)

select
    products.product_id,
    products.product_category_name                                          as category_name_pt,
    -- 2 categories have no English name in the translation file, and 610 products have no category
    coalesce(
        translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    )                                                                       as category,
    cast(products.product_photos_qty as integer)                            as photo_count,
    cast(products.product_weight_g as integer)                              as weight_g,
    cast(products.product_length_cm as integer)
        * cast(products.product_height_cm as integer)
        * cast(products.product_width_cm as integer)                        as volume_cm3
from products
left join translation
    on products.product_category_name = translation.product_category_name
