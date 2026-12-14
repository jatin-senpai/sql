# E-Commerce Order Management System — PostgreSQL Practical Project

A standalone, GitHub-ready **PostgreSQL** practical demonstration project built for technical interviews and software engineering placement assessments. It models an **E-Commerce Order Management System (OMS)** with 8 normalized tables, 2 reusable reporting views, targeted indexes, and 26 documented SQL queries spanning CRUD, joins, aggregations, subqueries, CTEs, window functions, and ACID transactions.

---

## Project Structure

| File | Purpose | Execution Order |
|---|---|---|
| [schema.sql](schema.sql) | DDL: 8 tables, constraints, indexes, and 2 views (`vw_order_summary`, `vw_product_performance`) | `1` |
| [sample_data.sql](sample_data.sql) | Realistic seed data (10 customers, 5 categories, 12 products, 14 orders, 24 order items, payments, shipments, reviews) + sequence sync | `2` |
| [queries.sql](queries.sql) | **Q1–Q14**: `INSERT`/`UPDATE`/`DELETE`, filtering, sorting, `INNER`/`LEFT`/multi-table/self-joins, `GROUP BY`, `HAVING`, views | `3` |
| [advanced_queries.sql](advanced_queries.sql) | **Q15–Q26**: Subqueries, correlated subqueries (`EXISTS`/`NOT EXISTS`), CTEs, window functions (`RANK`, `DENSE_RANK`, `ROW_NUMBER`, `SUM OVER`, `LAG`), business analytics, and `COMMIT`/`ROLLBACK` transactions | `4` |
| [database_design.md](database_design.md) | Mermaid ER diagram, normalization rationale (1NF–3NF), `ON DELETE` policy, and indexing strategy | Reference |

---

## How to Run (PostgreSQL)

1. Create the database:
   ```bash
   createdb ecommerce_oms
   ```
2. Execute the SQL scripts in order:
   ```bash
   psql -d ecommerce_oms -f schema.sql
   psql -d ecommerce_oms -f sample_data.sql
   psql -d ecommerce_oms -f queries.sql
   psql -d ecommerce_oms -f advanced_queries.sql
   ```

> **Note on Execution Environment**: PostgreSQL (`psql`) was not installed on the local development machine where these scripts were authored, so live `psql` screenshots could not be captured here. All sample-data calculations and relational query outputs documented below were cross-verified against the seed dataset.

---

## Query Index & Verified Sample Outputs

### Core SQL (`queries.sql`)
- **Q1–Q3**: `INSERT` / `UPDATE` / `DELETE` with `RETURNING` on a temporary customer (`Kavya Deshmukh`), leaving the 10-customer seed dataset intact.
- **Q4**: Active products priced between ₹1,500 and ₹7,000 (`LIMIT 5`) → Top 5 led by `Noise-Cancelling Headphones` (₹6,999.00).
- **Q5**: Operational attention queue using `IN` and case-insensitive `ILIKE '%gst%'` → 4 orders.
- **Q6**: `INNER JOIN` across `orders`, `customers`, and settled `payments` → 12 paid orders.
- **Q7**: `LEFT JOIN` anti-join (`WHERE o.order_id IS NULL`) → Identifies `Neha Gupta` (0 orders).
- **Q8**: `LEFT JOIN` against non-cancelled sales → Identifies `4K Streaming Webcam` (`EL-WC-012`, 0 active units sold).
- **Q9**: 5-table `INNER JOIN` invoice breakdown → 24 line items across orders 1–14.
- **Q10**: `GROUP BY payment_method` (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX`) → Net Banking leads at ₹40,296.00 across 2 transactions.
- **Q11**: `GROUP BY` + `HAVING` (pre-aggregating `order_items` to avoid discount fan-out) → 4 customers > ₹10,000 net spend (`Aarav Sharma` ₹29,194.00, `Vikram Rathore` ₹28,096.00, `Priya Nair` ₹13,696.00, `Rohan Verma` ₹11,896.00).
- **Q12**: Category filter with `HAVING COUNT >= 3 AND AVG > 2000` → `Audio & Peripherals` (4 products, avg ₹4,724.00).
- **Q13**: Order status rollup using `vw_order_summary` → Delivered: 10 orders (₹84,179.00); total non-cancelled net value: ₹97,425.00 across 13 orders.
- **Q14**: Self-join on `categories` + `vw_product_performance` rollup.

### Advanced SQL & Analytics (`advanced_queries.sql`)
- **Q15**: Scalar subquery finding 4 products priced above the catalog average (₹4,324.00).
- **Q16**: Correlated subquery returning each active customer's most recent order.
- **Q17**: `EXISTS` + `NOT EXISTS` finding 5 purchased products that still have 0 customer reviews.
- **Q18**: CTE-based Customer Lifetime Value (CLV) segmentation (`VIP`, `Repeat Buyer`, `One-Time Buyer`, `Prospect`).
- **Q19**: Multi-step CTE + `LAG()` computing Month-over-Month revenue changes across Aug–Nov 2026 (`18,793.00` → `23,996.00` → `30,294.00` → `24,342.00`).
- **Q20**: `RANK()` and `DENSE_RANK()` partitioned by `category_name` for product revenue ranking.
- **Q21**: `ROW_NUMBER()` CTE returning up to the top 2 highest-value orders per customer (12 rows).
- **Q22**: `SUM() OVER` running cumulative net revenue (reaching ₹97,425.00) and percentage share per order.
- **Q23**: Repeat vs. One-Time Buyer revenue analysis → 4 Repeat Buyers (9 orders, ₹82,882.00 / 85.07% share) vs. 4 One-Time Buyers (4 orders, ₹14,543.00 / 14.93% share).
- **Q24**: Carrier delivery SLA (`BlueDart`: 52.6 hrs avg, `Xpressbees`: 68.0 hrs, `Delhivery`: 70.3 hrs).
- **Q25**: Atomic checkout transaction (`BEGIN`, `FOR UPDATE` row lock, `INSERT` order/item/payment, stock decrement, `COMMIT`).
- **Q26**: Atomic failure demo (`BEGIN`, temporary `INSERT`, `ROLLBACK`) confirming zero partial records persist.
