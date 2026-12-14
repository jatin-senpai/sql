-- ============================================================================
-- E-Commerce Order Management System (PostgreSQL Schema)
-- File: schema.sql
-- Execution Order: 1 of 4
--
-- Usage:
--   createdb ecommerce_oms
--   psql -d ecommerce_oms -f schema.sql
-- ============================================================================

-- Optional: Run these two lines manually as a superuser if creating the DB via psql:
-- CREATE DATABASE ecommerce_oms;
-- \c ecommerce_oms

-- Clean reset for idempotent re-runs in development
DROP VIEW IF EXISTS vw_product_performance CASCADE;
DROP VIEW IF EXISTS vw_order_summary CASCADE;

DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS shipments CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- ============================================================================
-- 1. CUSTOMERS
-- ============================================================================
CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    full_name     VARCHAR(120) NOT NULL,
    email         VARCHAR(180) NOT NULL UNIQUE,
    phone         VARCHAR(20)  NOT NULL,
    city          VARCHAR(80)  NOT NULL,
    state         VARCHAR(80)  NOT NULL,
    loyalty_tier  VARCHAR(20)  NOT NULL DEFAULT 'Bronze'
                  CHECK (loyalty_tier IN ('Bronze', 'Silver', 'Gold', 'Platinum')),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 2. CATEGORIES (Supports 1-level or multi-level parent hierarchy)
-- ============================================================================
CREATE TABLE categories (
    category_id         SERIAL PRIMARY KEY,
    category_name       VARCHAR(100) NOT NULL UNIQUE,
    parent_category_id  INT NULL REFERENCES categories(category_id) ON DELETE SET NULL
);

-- ============================================================================
-- 3. PRODUCTS
-- ============================================================================
CREATE TABLE products (
    product_id      SERIAL PRIMARY KEY,
    sku             VARCHAR(40)    NOT NULL UNIQUE,
    product_name    VARCHAR(160)   NOT NULL,
    category_id     INT            NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    unit_price      NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    stock_quantity  INT            NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    is_active       BOOLEAN        NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 4. ORDERS
-- ============================================================================
CREATE TABLE orders (
    order_id        SERIAL PRIMARY KEY,
    order_number    VARCHAR(30)    NOT NULL UNIQUE,
    customer_id     INT            NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_status    VARCHAR(20)    NOT NULL DEFAULT 'Pending'
                    CHECK (order_status IN ('Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled')),
    order_date      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    shipping_city   VARCHAR(80)    NOT NULL,
    shipping_state  VARCHAR(80)    NOT NULL,
    discount_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (discount_amount >= 0),
    notes           TEXT
);

-- ============================================================================
-- 5. ORDER_ITEMS (Junction table between orders and products)
-- Preserves unit_price_at_purchase so later catalog price changes do not
-- mutate historical order totals.
-- ============================================================================
CREATE TABLE order_items (
    order_item_id           SERIAL PRIMARY KEY,
    order_id                INT            NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id              INT            NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    quantity                INT            NOT NULL CHECK (quantity > 0),
    unit_price_at_purchase  NUMERIC(10, 2) NOT NULL CHECK (unit_price_at_purchase >= 0),
    UNIQUE (order_id, product_id)
);

-- ============================================================================
-- 6. PAYMENTS
-- ============================================================================
CREATE TABLE payments (
    payment_id       SERIAL PRIMARY KEY,
    order_id         INT            NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    payment_method   VARCHAR(30)    NOT NULL
                     CHECK (payment_method IN ('UPI', 'Credit Card', 'Debit Card', 'Net Banking', 'COD')),
    payment_status   VARCHAR(20)    NOT NULL
                     CHECK (payment_status IN ('Pending', 'Paid', 'Failed', 'Refunded')),
    amount_paid      NUMERIC(10, 2) NOT NULL CHECK (amount_paid >= 0),
    paid_at          TIMESTAMPTZ,
    transaction_ref  VARCHAR(64)    UNIQUE
);

-- ============================================================================
-- 7. SHIPMENTS
-- ============================================================================
CREATE TABLE shipments (
    shipment_id      SERIAL PRIMARY KEY,
    order_id         INT          NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE CASCADE,
    carrier          VARCHAR(60)  NOT NULL,
    tracking_number  VARCHAR(60)  NOT NULL UNIQUE,
    shipment_status  VARCHAR(20)  NOT NULL DEFAULT 'Preparing'
                     CHECK (shipment_status IN ('Preparing', 'In Transit', 'Delivered', 'Returned')),
    shipped_at       TIMESTAMPTZ,
    delivered_at     TIMESTAMPTZ,
    CHECK (delivered_at IS NULL OR shipped_at IS NULL OR delivered_at >= shipped_at)
);

-- ============================================================================
-- 8. REVIEWS (One review per customer per product)
-- ============================================================================
CREATE TABLE reviews (
    review_id       SERIAL PRIMARY KEY,
    product_id      INT         NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    customer_id     INT         NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    rating          SMALLINT    NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_comment  TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, customer_id)
);

-- ============================================================================
-- INDEXES (Designed around common join, filter, and sorting paths)
-- ============================================================================
CREATE INDEX idx_customers_city_state      ON customers(state, city);
CREATE INDEX idx_products_category_active  ON products(category_id, is_active);
CREATE INDEX idx_orders_customer_date      ON orders(customer_id, order_date DESC);
CREATE INDEX idx_orders_status             ON orders(order_status);
CREATE INDEX idx_order_items_order_id      ON order_items(order_id);
CREATE INDEX idx_order_items_product_id    ON order_items(product_id);
CREATE INDEX idx_payments_order_status     ON payments(order_id, payment_status);
CREATE INDEX idx_reviews_product_id        ON reviews(product_id);

-- Partial index for fast operational lookup of low-stock active products
CREATE INDEX idx_products_low_stock
    ON products(stock_quantity)
    WHERE is_active = TRUE AND stock_quantity <= 15;

-- ============================================================================
-- VIEWS (Reusable business reporting abstractions)
-- ============================================================================

-- View 1: Order financial and fulfillment summary
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id,
    o.order_number,
    o.order_date,
    o.order_status,
    c.customer_id,
    c.full_name AS customer_name,
    c.loyalty_tier,
    o.shipping_city,
    o.shipping_state,
    COALESCE(SUM(oi.quantity), 0) AS total_units,
    COALESCE(SUM(oi.quantity * oi.unit_price_at_purchase), 0.00) AS gross_amount,
    o.discount_amount,
    GREATEST(COALESCE(SUM(oi.quantity * oi.unit_price_at_purchase), 0.00) - o.discount_amount, 0.00) AS net_amount,
    p.payment_method,
    p.payment_status,
    s.shipment_status
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN payments p ON o.order_id = p.order_id
LEFT JOIN shipments s ON o.order_id = s.order_id
GROUP BY
    o.order_id, o.order_number, o.order_date, o.order_status,
    c.customer_id, c.full_name, c.loyalty_tier,
    o.shipping_city, o.shipping_state, o.discount_amount,
    p.payment_method, p.payment_status, s.shipment_status;

-- View 2: Product sales & rating performance (excludes cancelled orders)
CREATE OR REPLACE VIEW vw_product_performance AS
SELECT
    pr.product_id,
    pr.sku,
    pr.product_name,
    cat.category_name,
    pr.unit_price AS current_price,
    pr.stock_quantity,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity ELSE 0 END), 0) AS units_sold,
    COALESCE(SUM(CASE WHEN o.order_status <> 'Cancelled' THEN oi.quantity * oi.unit_price_at_purchase ELSE 0 END), 0.00) AS total_revenue,
    ROUND(AVG(r.rating)::NUMERIC, 2) AS avg_rating,
    COUNT(DISTINCT r.review_id) AS review_count
FROM products pr
INNER JOIN categories cat ON pr.category_id = cat.category_id
LEFT JOIN order_items oi ON pr.product_id = oi.product_id
LEFT JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN reviews r ON pr.product_id = r.product_id
GROUP BY
    pr.product_id, pr.sku, pr.product_name,
    cat.category_name, pr.unit_price, pr.stock_quantity;
