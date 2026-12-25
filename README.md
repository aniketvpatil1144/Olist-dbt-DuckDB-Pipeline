# Olist dbt + DuckDB Pipeline

[![dbt build and docs](https://github.com/aniketvpatil1144/Olist-dbt-DuckDB-Pipeline/actions/workflows/dbt_build.yml/badge.svg)](https://github.com/aniketvpatil1144/Olist-dbt-DuckDB-Pipeline/actions/workflows/dbt_build.yml)
[![dbt docs](https://img.shields.io/badge/dbt%20docs-live-FF694B?logo=dbt&logoColor=white)](https://aniketvpatil1144.github.io/Olist-dbt-DuckDB-Pipeline/)
![dbt](https://img.shields.io/badge/dbt--core-1.12-FF694B?logo=dbt&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-2.0-FFF000?logo=duckdb&logoColor=black)
![Tests](https://img.shields.io/badge/data%20tests-92%20passing-16a34a)

An end-to-end **analytics engineering** project: raw CSV exports of about 100,000 real Brazilian e-commerce orders (Olist) are turned into tested, documented, analysis-ready tables with **dbt** and **DuckDB**. A **GitHub Actions** workflow rebuilds and re-tests everything on every push and every Monday, and publishes the docs site with the lineage graph.

My [Olist SQL case study](https://github.com/aniketvpatil1144/Olist-Ecommerce-SQL-Case-Study) answers business questions with one-off queries. This project shows the other half of the job: **building the tables** those questions should run on, so every dashboard uses the same definitions.

**[Open the live dbt docs and lineage graph →](https://aniketvpatil1144.github.io/Olist-dbt-DuckDB-Pipeline/)**

---

## At a glance

| | |
|---|---|
| **Data** | 8 raw tables, about 100k orders, 95k customers, 3k sellers (Sep 2016 to Oct 2018) |
| **Models** | 21: 7 staging, 3 intermediate, 6 core (facts and dimensions), 5 analytics marts |
| **Tests** | 92 data tests: 87 generic (unique, not null, relationships, accepted values, 3 custom) and 5 singular business-rule tests |
| **Build time** | about 6 seconds on a laptop |
| **Automation** | GitHub Actions: build + test on every push and pull request, weekly scheduled run, docs published to GitHub Pages |
| **Docs** | every model and key column described, 2 exposures (a dashboard and an analysis) |

## Lineage

![Model lineage](images/lineage.png)

The flow is the standard dbt layering:

| Layer | Materialised as | What it does |
|---|---|---|
| **Sources** | read directly from CSV | DuckDB reads `data/raw/*.csv` with every column as text, so all type casting happens in one visible place |
| **Staging** `stg_olist__*` | views | One model per source: rename, cast types, trim and pad text, drop zero-value junk rows, keep one review per order |
| **Intermediate** `int_*` | views | Join and enrich: items with category and seller region, payments rolled up per order, one wide order model with delivery and review metrics |
| **Core marts** `fct_*`, `dim_*` | tables | A star schema: `fct_orders`, `fct_order_items`, `dim_customers`, `dim_products`, `dim_sellers`, `dim_date` |
| **Analytics marts** `mart_*` | tables | Ready-made answers: monthly KPIs, delivery performance by state, seller scorecard, category Pareto, customer RFM segments |

## What each mart answers

| Mart | Question | Sample result |
|---|---|---|
| `mart_monthly_kpis` | How are orders, GMV, new customers, late deliveries and reviews trending? | GMV was **+140%** in Jan to Aug 2018 vs the same months of 2017. The late-delivery rate hit **19%** in Mar 2018, and the average review fell to 3.76★ that month |
| `mart_delivery_performance` | Where are deliveries slow and late? | São Paulo: 8.7 days, 4.5% late. Alagoas: 24.5 days, **21% late**. Across states, late orders average about **2.3★**, against 4.1 to 4.5★ for on-time orders |
| `mart_seller_scorecard` | Which sellers should account managers reward or fix? | 480 **Star** sellers (4.44★, 2.6% late) and 94 **At risk** sellers (3.23★, 17% late) |
| `mart_category_performance` | Which categories drive revenue? | **17 of 74** categories bring 80% of revenue |
| `mart_customer_rfm` | Who are our best, newest and lost customers? | 8 segments. Only about 3% of customers ever order twice, so frequency is scored 1, 2 or 3+ orders, not by quintile |

All mart outputs are in [`results/`](results) (the 95k-row RFM table is saved as a per-segment summary).

## Data quality: what the tests check

**Generic tests** in the `.yml` files:
- Primary keys are `unique` and `not_null` at every layer.
- Foreign keys use `relationships` tests: every order has a customer, every item a product and seller, every state a region.
- `accepted_values` for order status, payment type, seller tier and RFM segment.
- Custom generic tests in [`tests/generic`](tests/generic): `is_positive`, `value_between` (review score 1 to 5, rates 0 to 1) and `row_count_between`, which catches an empty load or a join that suddenly multiplies rows.

**Singular business-rule tests** in [`tests/`](tests):

| Test | Rule |
|---|---|
| `assert_payments_match_order_value` | Amount paid = item prices + freight for delivered orders. It fails if more than 2% of orders are off by over BRL 1 (actual: 0.26%, from instalment interest and vouchers) |
| `assert_delivery_not_before_purchase` | No order is delivered before it was bought |
| `assert_monthly_gmv_reconciles` | The monthly mart adds up to exactly the GMV in `fct_orders` |
| `assert_one_first_order_per_customer` | Every customer has exactly one "first order" |
| `assert_customer_order_counts_match` | Order counts in `dim_customers` match `fct_orders` |

## Data issues found and how they are handled

| Issue in the raw data | Where it is handled |
|---|---|
| A real person gets a new `customer_id` on every order | `customer_unique_id` is used to count customers and repeat buying |
| 547 orders have more than one review | `stg_olist__reviews` keeps the latest, so there is one review per order |
| 3 payments are type `not_defined` with value 0 | Dropped in `stg_olist__payments` |
| 610 products have no category, and 2 categories have no English name | Fall back to the Portuguese name, then `unknown` |
| Zip codes lost their leading zeros | `lpad(..., 5, '0')` in staging |
| Sep to Dec 2016 and Sep to Oct 2018 have only a handful of orders | `is_reliable_month` flag in `mart_monthly_kpis` keeps them out of trend charts |
| Ties in RFM scoring gave slightly different segments on each run | A tiebreaker on `customer_unique_id`, plus rounded metrics, so every build returns identical results |

> **Definition note:** an order counts as *late* when it arrives on a **later calendar date** than the one promised at checkout. My SQL case study compared full timestamps, which also counts same-day deliveries as late, so its late rates are a little higher.

## Automation (GitHub Actions)

[`.github/workflows/dbt_build.yml`](.github/workflows/dbt_build.yml) runs on every push and pull request, every Monday at 08:00 IST, and on demand:

1. Install the pinned dbt and DuckDB versions.
2. Download the raw data with [`scripts/get_data.py`](scripts/get_data.py), which checks each file against a SHA-256 hash.
3. `dbt debug`, then `dbt build`: seeds, all 21 models and all 92 tests, in dependency order. Any failing test fails the run.
4. Export the marts to CSV and attach them to the run.
5. `dbt docs generate --static`, then publish the docs to **GitHub Pages** (main branch only).

## Run it yourself

```bash
git clone https://github.com/aniketvpatil1144/Olist-dbt-DuckDB-Pipeline.git
cd Olist-dbt-DuckDB-Pipeline
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt

python scripts/get_data.py                 # downloads and unpacks the 8 CSVs into data/raw
dbt build --profiles-dir .                 # builds olist.duckdb and runs every test
dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .   # browse docs and lineage
python scripts/export_marts.py             # optional: refresh results/*.csv
python scripts/draw_lineage.py             # optional: redraw images/lineage.png (needs Graphviz)
```

Query the result in any DuckDB client:

```sql
select purchase_month, orders, gmv, late_delivery_rate, avg_review_score
from analytics.mart_monthly_kpis
where is_reliable_month
order by purchase_month;
```

## Project structure

```
├── .github/workflows/dbt_build.yml   CI: build, test, publish docs
├── models/
│   ├── staging/        7 views + sources and tests
│   ├── intermediate/   3 views
│   └── marts/
│       ├── core/       facts and dimensions (tables)
│       └── analytics/  business marts + exposures (tables)
├── macros/             safe_divide, days_between, raw_csv, schema naming
├── tests/              5 singular tests + 3 custom generic tests
├── seeds/              Brazilian states and regions
├── scripts/            get_data, export_marts, draw_lineage
├── results/            mart outputs as CSV
├── images/             lineage graph and docs screenshot
├── dbt_project.yml
└── profiles.yml        local DuckDB connection (no secrets)
```

![dbt docs](images/dbt_docs_model.png)

## Skills shown

dbt (sources, staging/intermediate/mart layers, ref and source, seeds, macros, Jinja, vars, generic and singular tests, exposures, docs) · dimensional modelling (star schema) · DuckDB · SQL window functions (`row_number`, `ntile`, `lag`, `percent_rank`, running totals) · data quality engineering · CI/CD with GitHub Actions · GitHub Pages

## Related projects

- [Olist SQL case study](https://github.com/aniketvpatil1144/Olist-Ecommerce-SQL-Case-Study): 21 business questions in MySQL on the same data
- [Olist customer segmentation and repeat-purchase model](https://github.com/aniketvpatil1144/Olist-Customer-Segmentation-RFM): builds on `mart_customer_rfm`
- [Portfolio website](https://aniketvpatil1144.github.io/)

## Data source and licence

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle, licensed **CC BY-NC-SA 4.0**. The data is real and anonymised; it is used here for non-commercial learning and portfolio purposes. The code in this repository is my own work.

---

Built by **Aniket Patil**, Senior Data Analyst · [LinkedIn](https://www.linkedin.com/in/aniket-v-patil) · [GitHub](https://github.com/aniketvpatil1144)
