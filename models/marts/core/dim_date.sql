-- A calendar covering every day in the data, for time-series charts with no gaps.
with days as (
    select cast(day as date) as date_day
    from range(date '2016-09-01', date '2018-11-01', interval 1 day) as t(day)
)

select
    date_day,
    year(date_day)                              as year,
    quarter(date_day)                           as quarter,
    month(date_day)                             as month,
    strftime(date_day, '%b %Y')                 as month_label,
    cast(date_trunc('month', date_day) as date) as month_start,
    isodow(date_day)                            as iso_day_of_week,
    dayname(date_day)                           as day_name,
    isodow(date_day) in (6, 7)                  as is_weekend
from days
