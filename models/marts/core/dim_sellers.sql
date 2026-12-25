select
    sellers.seller_id,
    sellers.city,
    sellers.state_code,
    regions.region
from {{ ref('stg_olist__sellers') }} as sellers
left join {{ ref('brazil_state_regions') }} as regions
    on sellers.state_code = regions.state_code
