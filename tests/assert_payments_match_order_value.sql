-- For delivered orders, the amount paid should equal item prices plus freight.
-- Instalment interest and vouchers cause small gaps, so the test fails only if more than 2% of orders differ by over BRL 1.
with checked as (
    select abs(coalesce(amount_paid, 0) - order_value) > 1 as is_mismatch
    from {{ ref('fct_orders') }}
    where order_status = 'delivered'
)

select avg(case when is_mismatch then 1.0 else 0.0 end) as mismatch_share
from checked
having avg(case when is_mismatch then 1.0 else 0.0 end) > 0.02
