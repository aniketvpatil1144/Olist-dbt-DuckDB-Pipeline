select
    product_id,
    category,
    category_name_pt,
    photo_count,
    weight_g,
    volume_cm3
from {{ ref('stg_olist__products') }}
