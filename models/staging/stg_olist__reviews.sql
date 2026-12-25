with source as (
    select * from {{ source('olist', 'olist_order_reviews_dataset') }}
),

typed as (
    select
        review_id,
        order_id,
        cast(review_score as integer)               as review_score,
        nullif(trim(review_comment_title), '')      as comment_title,
        nullif(trim(review_comment_message), '')    as comment_message,
        cast(review_creation_date as timestamp)     as review_created_at,
        cast(review_answer_timestamp as timestamp)  as review_answered_at
    from source
),

-- A few hundred orders have more than one review. Keep the latest one, so this model has exactly one row per order.
ranked as (
    select
        *,
        row_number() over (partition by order_id order by review_answered_at desc, review_id) as review_rank
    from typed
)

select
    review_id,
    order_id,
    review_score,
    comment_title,
    comment_message,
    comment_message is not null as has_comment,
    review_created_at,
    review_answered_at
from ranked
where review_rank = 1
