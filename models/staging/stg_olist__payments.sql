with source as (
    select * from {{ source('olist', 'olist_order_payments_dataset') }}
)

select
    order_id || '-' || payment_sequential     as payment_key,
    order_id,
    cast(payment_sequential as integer)       as payment_sequence,
    payment_type,
    cast(payment_installments as integer)     as installments,
    cast(payment_value as decimal(12, 2))     as payment_value
from source
-- 3 rows have payment type "not_defined" and value 0: they carry no money, so they are dropped here
where payment_type <> 'not_defined'
