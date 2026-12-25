"""Export every analytics mart from olist.duckdb to results/<mart>.csv, so the outputs can be browsed on GitHub."""
import pathlib

import duckdb

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "results"
OUT.mkdir(exist_ok=True)

con = duckdb.connect(str(ROOT / "olist.duckdb"), read_only=True)
marts = [row[0] for row in con.execute(
    "select table_name from information_schema.tables where table_schema = 'analytics' order by 1"
).fetchall()]
# The customer-level RFM mart has ~95,000 rows (7 MB), so a per-segment summary is saved instead.
QUERIES = {
    "mart_customer_rfm": """
        select segment, count(*) as customers, round(100.0 * count(*) / sum(count(*)) over (), 1) as pct_customers,
               round(avg(recency_days)) as avg_recency_days, round(avg(order_count), 2) as avg_orders,
               round(avg(lifetime_value), 2) as avg_lifetime_value, round(sum(lifetime_value), 2) as total_value
        from analytics.mart_customer_rfm group by segment order by total_value desc""",
}
for mart in marts:
    name = f"{mart}_summary" if mart in QUERIES else mart
    path = OUT / f"{name}.csv"
    query = QUERIES.get(mart, f"select * from analytics.{mart}")
    con.execute(f"copy ({query}) to '{path.as_posix()}' (header, delimiter ',')")
    rows = con.execute(f"select count(*) from analytics.{mart}").fetchone()[0]
    print(f"{mart}: {rows:,} rows -> results/{path.name}")
