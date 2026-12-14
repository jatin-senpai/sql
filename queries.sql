-- ============================================================================
-- E-Commerce Order Management System — Core SQL Queries (Q1–Q14)
-- File: queries.sql
-- Execution Order: 3 of 4
--
-- Covers:
--   - INSERT, UPDATE, DELETE (CRUD with RETURNING)
--   - Filtering & Sorting (WHERE, BETWEEN, ILIKE, ORDER BY, LIMIT)
--   - INNER JOIN, LEFT JOIN, Multi-table JOINs, Self-JOIN
--   - GROUP BY, HAVING, Aggregate Functions (COUNT, SUM, AVG, MIN, MAX)
--   - Querying Views
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1. [INSERT] Add a new customer record and return the generated ID
-- Purpose: Demonstrate single-row INSERT with PostgreSQL RETURNING clause.
-- Expected Output: 1 row returned with the newly assigned customer_id (11).
-- ----------------------------------------------------------------------------
INSERT INTO customers (full_name, email, phone, city, state, loyalty_tier)
VALUES ('Kavya Deshmukh', 'kavya.deshmukh@example.com', '+91-9811122334', 'Nagpur', 'Maharashtra', 'Bronze')
RETURNING customer_id, full_name, email, loyalty_tier, created_at;

-- ----------------------------------------------------------------------------
-- Q2. [UPDATE] Upgrade the newly added customer's loyalty tier
-- Purpose: Demonstrate targeted UPDATE with WHERE filter and RETURNING.
-- Expected Output: 1 row returned showing loyalty_tier updated to 'Silver'.
-- ----------------------------------------------------------------------------
UPDATE customers
SET loyalty_tier = 'Silver'
WHERE email = 'kavya.deshmukh@example.com'
RETURNING customer_id, full_name, loyalty_tier;

-- ----------------------------------------------------------------------------
-- Q3. [DELETE] Remove the temporary demo customer created in Q1
-- Purpose: Demonstrate safe DELETE on a customer with no dependent orders.
--          (Customers with orders are protected by ON DELETE RESTRICT.)
-- Expected Output: 1 row deleted and returned; core 10-customer dataset intact.
-- ----------------------------------------------------------------------------
DELETE FROM customers
WHERE email = 'kavya.deshmukh@example.com'
RETURNING customer_id, full_name, email;

-- ----------------------------------------------------------------------------
-- Q4. [SELECT + FILTER + SORT] Mid-range active catalog products
-- Purpose: Retrieve active products priced between INR 1,500 and 7,000,
--          ordered from highest to lowest price (top 5).
-- Expected Output: 5 rows starting with Noise-Cancelling Headphones (6999.00),
--                  4K Streaming Webcam (5499.00), and Mechanical Keyboard 75% (4499.00).
-- ----------------------------------------------------------------------------
SELECT
    product_id,
    sku,
    product_name,
    unit_price,
    stock_quantity
FROM products
WHERE is_active = TRUE
  AND unit_price BETWEEN 1500.00 AND 7000.00
ORDER BY unit_price DESC, product_name ASC
LIMIT 5;

-- ----------------------------------------------------------------------------
-- Q5. [SELECT + ILIKE + STATUS FILTER] Operational attention queue
-- Purpose: Find active orders not yet delivered or flagged with GST notes,
--          using case-insensitive pattern matching (ILIKE).
-- Expected Output: 4 rows (orders 13 Pending, 12 Confirmed, 11 Shipped,
--                  and 4 Delivered with 'Corporate GST invoice').
-- ----------------------------------------------------------------------------
SELECT
    order_id,
    order_number,
    order_status,
    shipping_city,
    order_date,
    COALESCE(notes, 'No special instructions') AS delivery_notes
FROM orders
WHERE order_status IN ('Pending', 'Confirmed', 'Shipped')
   OR notes ILIKE '%gst%'
ORDER BY order_date DESC;

-- ----------------------------------------------------------------------------
-- Q6. [INNER JOIN] Paid orders with customer and payment details
-- Purpose: Combine orders, customers, and settled payments to verify
--          collected revenue per order.
-- Expected Output: 12 rows (excludes Cancelled/Refunded order 6 and
--                  Failed-payment order 13).
-- ----------------------------------------------------------------------------
SELECT
    o.order_number,
    c.full_name AS customer_name,
    c.city,
    o.order_status,
    p.payment_method,
    p.amount_paid,
    p.paid_at
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
INNER JOIN payments p  ON o.order_id = p.order_id
WHERE p.payment_status = 'Paid'
ORDER BY p.paid_at DESC;

-- ----------------------------------------------------------------------------
-- Q7. [LEFT JOIN] Identify customers with zero orders (Inactive prospects)
-- Purpose: Use LEFT JOIN + IS NULL anti-join pattern for re-engagement campaigns.
-- Expected Output: 1 row (customer_id 10, Neha Gupta from Lucknow).
-- ----------------------------------------------------------------------------
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    c.city,
    c.loyalty_tier
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- ----------------------------------------------------------------------------
-- Q8. [LEFT JOIN] Products with zero non-cancelled demand
-- Purpose: Identify slow-moving catalog items with no active/completed sales
--          by LEFT JOINing against non-cancelled order line items.
-- Expected Output: 1 row (product_id 12, EL-WC-012, 4K Streaming Webcam).
-- ----------------------------------------------------------------------------
SELECT
    pr.product_id,
    pr.sku,
    pr.product_name,
    pr.unit_price,
    pr.stock_quantity
FROM products pr
LEFT JOIN (
    SELECT DISTINCT oi.product_id
    FROM order_items oi
    INNER JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
) active_sales ON pr.product_id = active_sales.product_id
WHERE active_sales.product_id IS NULL
ORDER BY pr.product_id;

-- ----------------------------------------------------------------------------
-- Q9. [MULTI-TABLE JOIN] Complete line-item invoice breakdown (5 tables)
-- Purpose: Join orders, customers, order_items, products, and categories
--          for granular order auditing.
-- Expected Output: 24 line items across orders 1–14 with computed line_total.
-- ----------------------------------------------------------------------------
SELECT
    o.order_number,
    o.order_status,
    c.full_name AS customer_name,
    cat.category_name,
    pr.sku,
    pr.product_name,
    oi.quantity,
    oi.unit_price_at_purchase,
    (oi.quantity * oi.unit_price_at_purchase) AS line_total
FROM orders o
INNER JOIN customers c    ON o.customer_id = c.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products pr    ON oi.product_id = pr.product_id
INNER JOIN categories cat ON pr.category_id = cat.category_id
ORDER BY o.order_date, o.order_id, pr.product_id;

-- ----------------------------------------------------------------------------
-- Q10. [GROUP BY + AGGREGATES] Payment method performance breakdown
-- Purpose: Summarize transaction count, total collected, average ticket size,
--          and min/max amounts for settled payments.
-- Expected Output: 5 rows (Net Banking, Credit Card, UPI, Debit Card, COD)
--                  sorted by total_collected descending.
-- ----------------------------------------------------------------------------
SELECT
    payment_method,
    COUNT(*)                   AS successful_transactions,
    SUM(amount_paid)           AS total_collected,
    ROUND(AVG(amount_paid), 2) AS avg_order_payment,
    MIN(amount_paid)           AS min_payment,
    MAX(amount_paid)           AS max_payment
FROM payments
WHERE payment_status = 'Paid'
GROUP BY payment_method
ORDER BY total_collected DESC;

-- ----------------------------------------------------------------------------
-- Q11. [GROUP BY + HAVING] High-value customers (Net spend > INR 10,000)
-- Purpose: Pre-aggregate order line items to avoid discount fan-out when
--          joining, then filter high-value customers with HAVING.
-- Expected Output: 4 rows — Aarav Sharma (29,194.00), Vikram Rathore (28,096.00),
--                  Priya Nair (13,696.00), and Rohan Verma (11,896.00).
-- ----------------------------------------------------------------------------
SELECT
    c.customer_id,
    c.full_name,
    c.loyalty_tier,
    COUNT(o.order_id) AS valid_orders,
    SUM(ot.gross_total) AS gross_spend,
    SUM(o.discount_amount) AS total_discounts,
    SUM(ot.gross_total - o.discount_amount) AS net_spend
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
INNER JOIN (
    SELECT
        order_id,
        SUM(quantity * unit_price_at_purchase) AS gross_total
    FROM order_items
    GROUP BY order_id
) ot ON o.order_id = ot.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY c.customer_id, c.full_name, c.loyalty_tier
HAVING SUM(ot.gross_total - o.discount_amount) > 10000.00
ORDER BY net_spend DESC;

-- ----------------------------------------------------------------------------
-- Q12. [GROUP BY + HAVING] Well-stocked categories with higher price points
-- Purpose: Find categories containing at least 3 active products and an
--          average catalog price above INR 2,000.
-- Expected Output: 1 row (Audio & Peripherals: 4 products, avg 4724.00).
-- ----------------------------------------------------------------------------
SELECT
    cat.category_name,
    COUNT(pr.product_id)         AS active_product_count,
    ROUND(AVG(pr.unit_price), 2) AS avg_unit_price,
    SUM(pr.stock_quantity)       AS total_stock_units
FROM categories cat
INNER JOIN products pr ON cat.category_id = pr.category_id
WHERE pr.is_active = TRUE
GROUP BY cat.category_id, cat.category_name
HAVING COUNT(pr.product_id) >= 3
   AND AVG(pr.unit_price) > 2000.00
ORDER BY avg_unit_price DESC;

-- ----------------------------------------------------------------------------
-- Q13. [VIEW QUERY] Order status & net revenue summary via vw_order_summary
-- Purpose: Leverage the pre-built vw_order_summary view for clean reporting
--          without repeating multi-table join logic.
-- Expected Output: 5 rows (Delivered, Shipped, Confirmed, Pending, Cancelled)
--                  showing order counts and net order value.
-- ----------------------------------------------------------------------------
SELECT
    order_status,
    COUNT(*)        AS order_count,
    SUM(total_units) AS total_items_ordered,
    SUM(net_amount) AS total_net_value
FROM vw_order_summary
GROUP BY order_status
ORDER BY total_net_value DESC;

-- ----------------------------------------------------------------------------
-- Q14. [SELF-JOIN + VIEW] Category hierarchy & product performance rollup
-- Purpose: Self-join categories to show parent-child relationships alongside
--          sales performance from vw_product_performance.
-- Expected Output: 5 categories with parent category names (or 'Top-Level')
--                  and aggregated units sold & revenue.
-- ----------------------------------------------------------------------------
SELECT
    child.category_name AS category,
    COALESCE(parent.category_name, 'Top-Level') AS parent_category,
    COUNT(vp.product_id) AS catalog_skus,
    COALESCE(SUM(vp.units_sold), 0) AS total_units_sold,
    COALESCE(SUM(vp.total_revenue), 0.00) AS gross_category_revenue
FROM categories child
LEFT JOIN categories parent ON child.parent_category_id = parent.category_id
LEFT JOIN vw_product_performance vp ON child.category_name = vp.category_name
GROUP BY child.category_id, child.category_name, parent.category_name
ORDER BY gross_category_revenue DESC;
