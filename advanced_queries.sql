-- ============================================================================
-- E-Commerce Order Management System — Advanced SQL & Analytics (Q15–Q26)
-- File: advanced_queries.sql
-- Execution Order: 4 of 4
--
-- Covers:
--   - Non-correlated & Correlated Subqueries (including NOT EXISTS)
--   - Single & Multi-step CTEs (WITH)
--   - Window Functions (RANK, DENSE_RANK, ROW_NUMBER, SUM OVER, LAG)
--   - Business Analytics (Customer Segmentation, Repeat Rate, Carrier SLA)
--   - Transactions (COMMIT and ROLLBACK with row locking)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q15. [SUBQUERY] Products priced above the overall catalog average
-- Purpose: Compare individual SKU prices against a scalar subquery average.
-- Expected Output: 4 products priced above 4,324.00 (Monitor, Headphones,
--                  4K Webcam, Mechanical Keyboard).
-- ----------------------------------------------------------------------------
SELECT
    product_id,
    sku,
    product_name,
    unit_price,
    ROUND(unit_price - (SELECT AVG(unit_price) FROM products), 2) AS diff_from_avg
FROM products
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
ORDER BY unit_price DESC;

-- ----------------------------------------------------------------------------
-- Q16. [CORRELATED SUBQUERY] Latest non-cancelled order per customer
-- Purpose: Use a correlated subquery to match each customer's maximum
--          order_date without window functions.
-- Expected Output: 8 rows (one latest active/delivered order for each customer
--                  who has at least one non-cancelled order).
-- ----------------------------------------------------------------------------
SELECT
    c.customer_id,
    c.full_name,
    o.order_number,
    o.order_status,
    o.order_date
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status <> 'Cancelled'
  AND o.order_date = (
      SELECT MAX(o2.order_date)
      FROM orders o2
      WHERE o2.customer_id = c.customer_id
        AND o2.order_status <> 'Cancelled'
  )
ORDER BY o.order_date DESC;

-- ----------------------------------------------------------------------------
-- Q17. [CORRELATED SUBQUERY — EXISTS / NOT EXISTS] Ordered products with no reviews
-- Purpose: Identify products with confirmed sales that have not yet received
--          any customer review, useful for automated review-request emails.
-- Expected Output: 5 rows (products 6, 7, 8, 10, 11).
-- ----------------------------------------------------------------------------
SELECT
    pr.product_id,
    pr.sku,
    pr.product_name
FROM products pr
WHERE EXISTS (
    SELECT 1
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE oi.product_id = pr.product_id
      AND o.order_status <> 'Cancelled'
)
AND NOT EXISTS (
    SELECT 1
    FROM reviews r
    WHERE r.product_id = pr.product_id
)
ORDER BY pr.product_id;

-- ----------------------------------------------------------------------------
-- Q18. [CTE] Customer Lifetime Value (CLV) & Behavioral Segmentation
-- Purpose: Aggregate customer spending in a CTE and classify every customer
--          (including 0-order prospects) into actionable segments.
-- Expected Output: All 10 customers segmented into VIP, Repeat Buyer,
--                  One-Time Buyer, or Prospect.
-- ----------------------------------------------------------------------------
WITH customer_spend AS (
    SELECT
        c.customer_id,
        c.full_name,
        c.city,
        c.loyalty_tier,
        COUNT(CASE WHEN o.order_status <> 'Cancelled' THEN 1 END) AS active_orders,
        COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN v.net_amount ELSE 0 END), 0.00) AS lifetime_net_spend,
        MAX(CASE WHEN o.order_status <> 'Cancelled' THEN o.order_date END) AS last_order_date
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    LEFT JOIN vw_order_summary v ON o.order_id = v.order_id
    GROUP BY c.customer_id, c.full_name, c.city, c.loyalty_tier
)
SELECT
    customer_id,
    full_name,
    city,
    loyalty_tier,
    active_orders,
    lifetime_net_spend,
    CASE
        WHEN lifetime_net_spend >= 20000 THEN 'VIP'
        WHEN active_orders >= 2          THEN 'Repeat Buyer'
        WHEN active_orders = 1           THEN 'One-Time Buyer'
        ELSE 'Prospect'
    END AS customer_segment,
    last_order_date
FROM customer_spend
ORDER BY lifetime_net_spend DESC, customer_id ASC;

-- ----------------------------------------------------------------------------
-- Q19. [MULTI-STEP CTE + LAG] Monthly Revenue & Month-over-Month Growth
-- Purpose: Summarize monthly net revenue (excluding cancelled orders), then
--          compute previous-month revenue and MoM % change.
-- Expected Output: 4 monthly rows (Aug–Nov 2026) with MoM variance.
-- ----------------------------------------------------------------------------
WITH monthly_orders AS (
    SELECT
        DATE_TRUNC('month', order_date)::DATE AS order_month,
        COUNT(*)                              AS total_orders,
        SUM(net_amount)                       AS monthly_net_revenue
    FROM vw_order_summary
    WHERE order_status <> 'Cancelled'
    GROUP BY DATE_TRUNC('month', order_date)::DATE
),
monthly_with_prev AS (
    SELECT
        order_month,
        total_orders,
        monthly_net_revenue,
        LAG(monthly_net_revenue) OVER (ORDER BY order_month) AS prev_month_revenue
    FROM monthly_orders
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month_label,
    total_orders,
    monthly_net_revenue,
    prev_month_revenue,
    (monthly_net_revenue - prev_month_revenue) AS mom_revenue_change,
    ROUND(
        ((monthly_net_revenue - prev_month_revenue) / NULLIF(prev_month_revenue, 0)) * 100,
        2
    ) AS mom_growth_pct
FROM monthly_with_prev
ORDER BY order_month;

-- ----------------------------------------------------------------------------
-- Q20. [WINDOW FUNCTION — RANK & DENSE_RANK] Product revenue rank per category
-- Purpose: Rank products within each category by gross revenue to spotlight
--          category leaders.
-- Expected Output: 12 products partitioned across 5 categories with rank = 1
--                  for each category's top revenue generator.
-- ----------------------------------------------------------------------------
SELECT
    category_name,
    sku,
    product_name,
    units_sold,
    total_revenue,
    RANK()       OVER (PARTITION BY category_name ORDER BY total_revenue DESC) AS revenue_rank,
    DENSE_RANK() OVER (PARTITION BY category_name ORDER BY total_revenue DESC) AS revenue_dense_rank
FROM vw_product_performance
ORDER BY category_name, revenue_rank, product_name;

-- ----------------------------------------------------------------------------
-- Q21. [WINDOW FUNCTION — ROW_NUMBER] Top 2 highest-value orders per customer
-- Purpose: Assign deterministic row numbers per customer ordered by net_amount
--          DESC and filter to the top 2 orders each.
-- Expected Output: Up to 2 top orders per ordering customer (12 rows total).
-- ----------------------------------------------------------------------------
WITH ranked_customer_orders AS (
    SELECT
        customer_id,
        customer_name,
        order_number,
        order_date,
        order_status,
        net_amount,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY net_amount DESC, order_date DESC
        ) AS rn
    FROM vw_order_summary
    WHERE order_status <> 'Cancelled'
)
SELECT
    customer_id,
    customer_name,
    order_number,
    order_date,
    order_status,
    net_amount,
    rn AS customer_order_rank
FROM ranked_customer_orders
WHERE rn <= 2
ORDER BY customer_name, rn;

-- ----------------------------------------------------------------------------
-- Q22. [WINDOW FUNCTION — SUM OVER] Running cumulative revenue & revenue share
-- Purpose: Calculate chronological cumulative net revenue and each order's
--          percentage contribution to overall non-cancelled revenue.
-- Expected Output: 13 non-cancelled orders in chronological order with
--                  running_net_revenue reaching 97,425.00 on order 14.
-- ----------------------------------------------------------------------------
SELECT
    order_number,
    order_date::DATE AS order_day,
    customer_name,
    order_status,
    net_amount,
    SUM(net_amount) OVER (
        ORDER BY order_date, order_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_net_revenue,
    ROUND(
        (net_amount / NULLIF(SUM(net_amount) OVER (), 0)) * 100,
        2
    ) AS pct_of_total_revenue
FROM vw_order_summary
WHERE order_status <> 'Cancelled'
ORDER BY order_date, order_id;

-- ----------------------------------------------------------------------------
-- Q23. [BUSINESS ANALYTICS] Repeat vs One-Time Buyer Revenue Contribution
-- Purpose: Measure customer retention impact by comparing single-order buyers
--          against repeat buyers (2+ non-cancelled orders).
-- Expected Output: 2 rows — Repeat Buyers (4 customers, 9 orders, 82,882.00)
--                  vs One-Time Buyers (4 customers, 4 orders, 14,543.00).
-- ----------------------------------------------------------------------------
WITH buyer_counts AS (
    SELECT
        customer_id,
        COUNT(*)        AS order_count,
        SUM(net_amount) AS customer_revenue
    FROM vw_order_summary
    WHERE order_status <> 'Cancelled'
    GROUP BY customer_id
),
bucketed AS (
    SELECT
        CASE
            WHEN order_count >= 2 THEN 'Repeat Buyer (2+ orders)'
            ELSE 'One-Time Buyer (1 order)'
        END AS buyer_type,
        order_count,
        customer_revenue
    FROM buyer_counts
)
SELECT
    buyer_type,
    COUNT(*)                              AS customer_count,
    SUM(order_count)                      AS total_orders,
    SUM(customer_revenue)                 AS total_revenue,
    ROUND(AVG(customer_revenue), 2)       AS avg_customer_ltv,
    ROUND(
        (SUM(customer_revenue) / NULLIF(SUM(SUM(customer_revenue)) OVER (), 0)) * 100,
        2
    ) AS revenue_share_pct
FROM bucketed
GROUP BY buyer_type
ORDER BY total_revenue DESC;

-- ----------------------------------------------------------------------------
-- Q24. [BUSINESS ANALYTICS] Carrier Delivery SLA & Fulfillment Speed
-- Purpose: Evaluate shipping carriers by completed deliveries, average
--          transit duration (in hours and days), and fastest/slowest delivery.
-- Expected Output: 3 carriers (BlueDart, Delhivery, Xpressbees) ranked by
--                  fastest average delivery time.
-- ----------------------------------------------------------------------------
SELECT
    carrier,
    COUNT(*) AS total_shipments,
    COUNT(CASE WHEN shipment_status = 'Delivered' THEN 1 END) AS delivered_count,
    ROUND(AVG(EXTRACT(EPOCH FROM (delivered_at - shipped_at)) / 3600.0)::NUMERIC, 1) AS avg_delivery_hours,
    ROUND(AVG(EXTRACT(EPOCH FROM (delivered_at - shipped_at)) / 86400.0)::NUMERIC, 2) AS avg_delivery_days,
    MIN(delivered_at - shipped_at) AS fastest_delivery,
    MAX(delivered_at - shipped_at) AS slowest_delivery
FROM shipments
GROUP BY carrier
ORDER BY avg_delivery_hours ASC NULLS LAST;

-- ----------------------------------------------------------------------------
-- Q25. [TRANSACTION — COMMIT] Atomic Order Placement & Inventory Deduction
-- Purpose: Demonstrate an ACID-compliant checkout transaction that locks the
--          product row (FOR UPDATE), inserts order + item + payment, and
--          decrements stock atomically before COMMIT.
--          Uses a timestamp-derived order_number so repeated runs succeed cleanly.
-- Expected Output: Transaction commits cleanly; 1 new order created and
--                  product_id 2 stock decremented by 1.
-- ----------------------------------------------------------------------------
BEGIN;

WITH new_order AS (
    INSERT INTO orders (order_number, customer_id, order_status, shipping_city, shipping_state, discount_amount, notes)
    VALUES (
        'ORD-TX-' || TO_CHAR(clock_timestamp(), 'YYYYMMDDHH24MISSUS'),
        4,
        'Confirmed',
        'Chennai',
        'Tamil Nadu',
        0.00,
        'Transactional checkout demo'
    )
    RETURNING order_id
),
locked_product AS (
    SELECT product_id, unit_price, stock_quantity
    FROM products
    WHERE product_id = 2
      AND stock_quantity >= 1
    FOR UPDATE
),
inserted_item AS (
    INSERT INTO order_items (order_id, product_id, quantity, unit_price_at_purchase)
    SELECT no.order_id, lp.product_id, 1, lp.unit_price
    FROM new_order no
    CROSS JOIN locked_product lp
    RETURNING order_id, product_id, quantity, unit_price_at_purchase
),
updated_stock AS (
    UPDATE products p
    SET stock_quantity = p.stock_quantity - ii.quantity
    FROM inserted_item ii
    WHERE p.product_id = ii.product_id
    RETURNING p.product_id, p.stock_quantity
)
INSERT INTO payments (order_id, payment_method, payment_status, amount_paid, paid_at, transaction_ref)
SELECT
    ii.order_id,
    'UPI',
    'Paid',
    ii.quantity * ii.unit_price_at_purchase,
    NOW(),
    'TXN-DEMO-' || TO_CHAR(clock_timestamp(), 'YYYYMMDDHH24MISSUS')
FROM inserted_item ii;

COMMIT;

-- ----------------------------------------------------------------------------
-- Q26. [TRANSACTION — ROLLBACK] Atomic Rollback on Failed Checkout
-- Purpose: Demonstrate that when an operation fails or business validation
--          aborts mid-transaction, ROLLBACK reverts all earlier INSERTs so
--          no orphan order or inconsistent inventory remains.
-- Expected Output: Temporary order insert is undone; database remains clean.
-- ----------------------------------------------------------------------------
BEGIN;

INSERT INTO orders (order_number, customer_id, order_status, shipping_city, shipping_state, notes)
VALUES ('ORD-ROLLBACK-TEST', 5, 'Pending', 'Mumbai', 'Maharashtra', 'Should be rolled back');

-- Inspect inside transaction (row temporarily visible only to this session)
SELECT order_number, order_status
FROM orders
WHERE order_number = 'ORD-ROLLBACK-TEST';

-- Simulated business failure (e.g., payment authorization declined / stock shortage)
ROLLBACK;

-- Confirm zero partial records persisted after ROLLBACK
SELECT COUNT(*) AS rollback_test_rows_remaining
FROM orders
WHERE order_number = 'ORD-ROLLBACK-TEST';
