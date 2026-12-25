-- RFM (recency, frequency, monetary) scores and segments for every customer, measured at the analysis cut-off date.
-- Frequency is very skewed on Olist (about 97% buy once), so it is scored as 1, 2 or 3+ orders, not by quintile.
{% set cutoff = var('analysis_cutoff_date') %}

with customers as (
    select
        customer_unique_id,
        region,
        state_code,
        order_count,
        lifetime_value,
        avg_review_score,
        {{ days_between('last_order_at', "date '" ~ cutoff ~ "'") }} as recency_days
    from {{ ref('dim_customers') }}
    where cast(first_order_at as date) <= date '{{ cutoff }}'
),

scored as (
    select
        *,
        6 - ntile(5) over (order by recency_days, customer_unique_id)    as r_score,   -- 5 = bought most recently
        case when order_count >= 3 then 3 when order_count = 2 then 2 else 1 end as f_score,
        ntile(5) over (order by lifetime_value, customer_unique_id)      as m_score    -- 5 = spent the most
    from customers
)

select
    *,
    case
        when f_score >= 2 and r_score >= 4 and m_score >= 4  then 'Champions'
        when f_score >= 2 and r_score >= 3                   then 'Loyal'
        when f_score >= 2                                    then 'Lapsed repeat buyers'
        when r_score >= 4 and m_score >= 4                   then 'New high spenders'
        when r_score >= 4                                    then 'New customers'
        when r_score = 3                                     then 'Cooling down'
        when m_score >= 4                                    then 'Big spenders at risk'
        else 'Lost'
    end as segment
from scored
