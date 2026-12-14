# Database Design — E-Commerce Order Management System (PostgreSQL)

This document explains the entity relationships, normalization decisions, referential integrity rules, and indexing strategy implemented in `schema.sql`.

---

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : "places"
    CUSTOMERS ||--o{ REVIEWS : "writes"
    CATEGORIES ||--o{ CATEGORIES : "parent of"
    CATEGORIES ||--o{ PRODUCTS : "classifies"
    PRODUCTS ||--o{ ORDER_ITEMS : "ordered in"
    PRODUCTS ||--o{ REVIEWS : "receives"
    ORDERS ||--|{ ORDER_ITEMS : "contains"
    ORDERS ||--o{ PAYMENTS : "paid via"
    ORDERS ||--o| SHIPMENTS : "fulfilled by"

    CUSTOMERS {
        int customer_id PK
        varchar full_name
        varchar email UK
        varchar phone
        varchar city
        varchar state
        varchar loyalty_tier
        timestamptz created_at
    }

    CATEGORIES {
        int category_id PK
        varchar category_name UK
        int parent_category_id FK
    }

    PRODUCTS {
        int product_id PK
        varchar sku UK
        varchar product_name
        int category_id FK
        numeric unit_price
        int stock_quantity
        boolean is_active
        timestamptz created_at
    }

    ORDERS {
        int order_id PK
        varchar order_number UK
        int customer_id FK
        varchar order_status
        timestamptz order_date
        varchar shipping_city
        varchar shipping_state
        numeric discount_amount
        text notes
    }

    ORDER_ITEMS {
        int order_item_id PK
        int order_id FK
        int product_id FK
        int quantity
        numeric unit_price_at_purchase
    }

    PAYMENTS {
        int payment_id PK
        int order_id FK
        varchar payment_method
        varchar payment_status
        numeric amount_paid
        timestamptz paid_at
        varchar transaction_ref UK
    }

    SHIPMENTS {
        int shipment_id PK
        int order_id FK
        varchar carrier
        varchar tracking_number UK
        varchar shipment_status
        timestamptz shipped_at
        timestamptz delivered_at
    }

    REVIEWS {
        int review_id PK
        int product_id FK
        int customer_id FK
        smallint rating
        text review_comment
        timestamptz created_at
    }
```

---

## 2. Relationship Summary

| Relationship | Cardinality | Implementation |
|---|---|---|
| `customers` → `orders` | `1 : N` | `orders.customer_id` references `customers(customer_id)` |
| `categories` → `categories` | `1 : N` (Self-referencing) | `categories.parent_category_id` references `categories(category_id)` |
| `categories` → `products` | `1 : N` | `products.category_id` references `categories(category_id)` |
| `orders` ↔ `products` | `M : N` | Resolved via `order_items` with `UNIQUE (order_id, product_id)` |
| `orders` → `payments` | `1 : N` | `payments.order_id` references `orders(order_id)` (supports retries/refunds) |
| `orders` → `shipments` | `1 : 0..1` | `shipments.order_id` has both `UNIQUE` and `REFERENCES orders(order_id)` |
| `products` ↔ `customers` (reviews) | `M : N` | Resolved via `reviews` with `UNIQUE (product_id, customer_id)` |

---

## 3. Normalization Rationale (1NF → 3NF)

1. **First Normal Form (1NF)**: Every attribute holds an atomic value (no comma-separated product lists or multi-value columns). Order lines are separated into `order_items`.
2. **Second Normal Form (2NF)**: Every table uses a single-column surrogate primary key (`SERIAL`), and non-key columns depend on the full primary key. Composite uniqueness constraints (`UNIQUE (order_id, product_id)` on `order_items` and `UNIQUE (product_id, customer_id)` on `reviews`) prevent duplicate line items or duplicate reviews.
3. **Third Normal Form (3NF)**:
   - Category names live in `categories`, not repeated as raw strings in `products`.
   - Customer profile fields (`full_name`, `email`, `loyalty_tier`) live only in `customers`.
   - `order_items` does not store a redundant `line_total` column (computed dynamically as `quantity * unit_price_at_purchase`), preventing update anomalies.
   - **Intentional Historical Snapshot**: `order_items.unit_price_at_purchase` is *not* a 3NF violation—it captures the price agreed at checkout time so future catalog updates to `products.unit_price` do not alter past invoices.

---

## 4. Referential Integrity (`ON DELETE`) Strategy

| Foreign Key | Action | Why |
|---|---|---|
| `orders.customer_id` | `ON DELETE RESTRICT` | Prevents accidentally deleting a customer who has financial/order history. |
| `products.category_id` | `ON DELETE RESTRICT` | Prevents orphaned products when removing a category. |
| `order_items.product_id` | `ON DELETE RESTRICT` | Preserves historical order records even if a product is discontinued (use `is_active = FALSE` instead). |
| `order_items.order_id`, `payments.order_id`, `shipments.order_id` | `ON DELETE CASCADE` | Order line items, payment attempts, and shipment records have no independent lifecycle without their parent order. |
| `categories.parent_category_id` | `ON DELETE SET NULL` | Removing a parent category promotes child categories to top-level instead of deleting them. |

---

## 5. Constraints & Data Integrity Rules

- **`CHECK` constraints**:
  - Domain enums enforced cleanly via `CHECK` (`loyalty_tier`, `order_status`, `payment_method`, `payment_status`, `shipment_status`).
  - Numeric invariants: `unit_price > 0`, `stock_quantity >= 0`, `quantity > 0`, `discount_amount >= 0`, `rating BETWEEN 1 AND 5`.
  - Temporal invariant on `shipments`: `delivered_at >= shipped_at` when both timestamps exist.
- **`NUMERIC(10, 2)`** is used for all currency values instead of floating-point (`REAL`/`DOUBLE PRECISION`) to avoid binary rounding errors.
- **`TIMESTAMPTZ`** is used for timestamps so timezone offsets remain unambiguous.

---

## 6. Indexing & View Strategy

- **Composite Indexes**:
  - `idx_orders_customer_date (customer_id, order_date DESC)`: Accelerates customer order-history queries and latest-order lookups.
  - `idx_products_category_active (category_id, is_active)`: Speeds up active catalog filtering by category.
  - `idx_payments_order_status (order_id, payment_status)`: Optimizes payment reconciliation joins.
- **Partial Index**:
  - `idx_products_low_stock ON products(stock_quantity) WHERE is_active = TRUE AND stock_quantity <= 15`: Keeps the index compact by indexing only active SKUs needing restock.
- **Views**:
  - `vw_order_summary`: Centralizes order-level totals (`gross_amount`, `net_amount`), payment status, and shipment status so reporting queries avoid repeating 5-table joins or introducing line-item fan-out on `discount_amount`.
  - `vw_product_performance`: Aggregates non-cancelled sales units, revenue, and average customer ratings per SKU.
