-- ============================================================================
-- E-Commerce Order Management System (Realistic Seed Data)
-- File: sample_data.sql
-- Execution Order: 2 of 4
--
-- Usage:
--   psql -d ecommerce_oms -f sample_data.sql
-- ============================================================================

BEGIN;

-- 1. Customers (10 customers across Indian cities; customer 10 intentionally has 0 orders)
INSERT INTO customers (customer_id, full_name, email, phone, city, state, loyalty_tier, created_at) VALUES
(1,  'Aarav Sharma',      'aarav.sharma@example.com',    '+91-9810011001', 'Jaipur',    'Rajasthan',   'Platinum', '2026-01-05 10:15:00+05:30'),
(2,  'Priya Nair',        'priya.nair@example.com',      '+91-9820022002', 'Bengaluru', 'Karnataka',   'Gold',     '2026-01-14 14:30:00+05:30'),
(3,  'Rohan Verma',       'rohan.verma@example.com',     '+91-9830033003', 'Pune',      'Maharashtra', 'Gold',     '2026-02-02 09:45:00+05:30'),
(4,  'Ananya Iyer',       'ananya.iyer@example.com',     '+91-9840044004', 'Chennai',   'Tamil Nadu',  'Silver',   '2026-02-18 16:20:00+05:30'),
(5,  'Kabir Mehta',       'kabir.mehta@example.com',     '+91-9850055005', 'Mumbai',    'Maharashtra', 'Silver',   '2026-03-04 11:05:00+05:30'),
(6,  'Sneha Kulkarni',    'sneha.k@example.com',         '+91-9860066006', 'Pune',      'Maharashtra', 'Bronze',   '2026-03-19 18:10:00+05:30'),
(7,  'Vikram Rathore',    'vikram.r@example.com',        '+91-9870077007', 'Jaipur',    'Rajasthan',   'Gold',     '2026-04-01 12:00:00+05:30'),
(8,  'Meera Krishnan',    'meera.k@example.com',         '+91-9880088008', 'Hyderabad', 'Telangana',   'Bronze',   '2026-04-12 15:40:00+05:30'),
(9,  'Arjun Malhotra',    'arjun.m@example.com',         '+91-9890099009', 'Delhi',     'Delhi',       'Silver',   '2026-05-03 13:25:00+05:30'),
(10, 'Neha Gupta',        'neha.gupta@example.com',      '+91-9800010010', 'Lucknow',   'Uttar Pradesh','Bronze',  '2026-06-10 17:00:00+05:30');

-- 2. Categories (Top-level and child categories)
INSERT INTO categories (category_id, category_name, parent_category_id) VALUES
(1, 'Electronics',       NULL),
(2, 'Audio & Peripherals', 1),
(3, 'Workspace Gear',    NULL),
(4, 'Bags & Travel',     NULL),
(5, 'Smart Accessories',   1);

-- 3. Products (12 products; product 12 intentionally has 0 orders to demonstrate LEFT JOIN)
INSERT INTO products (product_id, sku, product_name, category_id, unit_price, stock_quantity, is_active) VALUES
(1,  'EL-KB-001', 'Mechanical Keyboard 75%',        2, 4499.00, 28, TRUE),
(2,  'EL-MS-002', 'Wireless Ergonomic Mouse',       2, 1899.00, 45, TRUE),
(3,  'EL-HB-003', 'USB-C 7-in-1 Hub',               5, 2299.00, 12, TRUE),
(4,  'EL-HD-004', 'Noise-Cancelling Headphones',    2, 6999.00, 9,  TRUE),
(5,  'EL-MN-005', '27-Inch IPS QHD Monitor',        1, 18999.00, 6, TRUE),
(6,  'WS-ST-006', 'Aluminum Laptop Stand',          3, 1499.00, 35, TRUE),
(7,  'WS-LP-007', 'LED Desk Light Bar',             3, 2199.00, 14, TRUE),
(8,  'WS-MT-008', 'Extended Wool Desk Mat',         3, 899.00,  50, TRUE),
(9,  'BG-BP-009', 'Water-Resistant Tech Backpack',  4, 3299.00, 19, TRUE),
(10, 'BG-SL-010', '14-Inch Padded Laptop Sleeve',   4, 999.00,  40, TRUE),
(11, 'EL-PB-011', '20000mAh PD Power Bank',         5, 2799.00, 11, TRUE),
(12, 'EL-WC-012', '4K Streaming Webcam',            2, 5499.00, 16, TRUE);

-- 4. Orders (14 orders across 2026-08 to 2026-11)
INSERT INTO orders (order_id, order_number, customer_id, order_status, order_date, shipping_city, shipping_state, discount_amount, notes) VALUES
(1,  'ORD-2026-0001', 1, 'Delivered', '2026-08-05 11:20:00+05:30', 'Jaipur',    'Rajasthan',   500.00, 'Leave with security desk'),
(2,  'ORD-2026-0002', 2, 'Delivered', '2026-08-12 15:10:00+05:30', 'Bengaluru', 'Karnataka',   0.00,   NULL),
(3,  'ORD-2026-0003', 3, 'Delivered', '2026-08-21 19:05:00+05:30', 'Pune',      'Maharashtra', 200.00, NULL),
(4,  'ORD-2026-0004', 1, 'Delivered', '2026-09-03 10:00:00+05:30', 'Jaipur',    'Rajasthan',   1000.00,'Corporate GST invoice'),
(5,  'ORD-2026-0005', 4, 'Delivered', '2026-09-11 13:45:00+05:30', 'Chennai',   'Tamil Nadu',  0.00,   NULL),
(6,  'ORD-2026-0006', 5, 'Cancelled', '2026-09-18 16:30:00+05:30', 'Mumbai',    'Maharashtra', 0.00,   'Customer changed delivery address'),
(7,  'ORD-2026-0007', 2, 'Delivered', '2026-10-02 09:30:00+05:30', 'Bengaluru', 'Karnataka',   300.00, NULL),
(8,  'ORD-2026-0008', 6, 'Delivered', '2026-10-10 14:15:00+05:30', 'Pune',      'Maharashtra', 0.00,   NULL),
(9,  'ORD-2026-0009', 7, 'Delivered', '2026-10-19 17:50:00+05:30', 'Jaipur',    'Rajasthan',   500.00, 'Call before delivery'),
(10, 'ORD-2026-0010', 1, 'Delivered', '2026-11-01 12:10:00+05:30', 'Jaipur',    'Rajasthan',   0.00,   NULL),
(11, 'ORD-2026-0011', 3, 'Shipped',   '2026-11-09 18:25:00+05:30', 'Pune',      'Maharashtra', 0.00,   NULL),
(12, 'ORD-2026-0012', 8, 'Confirmed', '2026-11-15 11:40:00+05:30', 'Hyderabad', 'Telangana',   150.00, NULL),
(13, 'ORD-2026-0013', 9, 'Pending',   '2026-11-20 20:05:00+05:30', 'Delhi',     'Delhi',       0.00,   'Awaiting UPI retry'),
(14, 'ORD-2026-0014', 7, 'Delivered', '2026-11-24 10:55:00+05:30', 'Jaipur',    'Rajasthan',   0.00,   NULL);

-- 5. Order Items
INSERT INTO order_items (order_id, product_id, quantity, unit_price_at_purchase) VALUES
-- Order 1 (Aarav): 4499 + 1899 = 6398 (discount 500 -> net 5898)
(1,  1, 1, 4499.00),
(1,  2, 1, 1899.00),
-- Order 2 (Priya): 6999 + 999 = 7998
(2,  4, 1, 6999.00),
(2, 10, 1, 999.00),
-- Order 3 (Rohan): 3299 + 2*899 = 5097 (discount 200 -> net 4897)
(3,  9, 1, 3299.00),
(3,  8, 2, 899.00),
-- Order 4 (Aarav): 18999 + 1499 = 20498 (discount 1000 -> net 19498)
(4,  5, 1, 18999.00),
(4,  6, 1, 1499.00),
-- Order 5 (Ananya): 2299 + 2199 = 4498
(5,  3, 1, 2299.00),
(5,  7, 1, 2199.00),
-- Order 6 (Kabir - Cancelled): 2799
(6, 11, 1, 2799.00),
-- Order 7 (Priya): 4499 + 1499 = 5998 (discount 300 -> net 5698)
(7,  1, 1, 4499.00),
(7,  6, 1, 1499.00),
-- Order 8 (Sneha): 2*1899 = 3798
(8,  2, 2, 1899.00),
-- Order 9 (Vikram): 18999 + 2299 = 21298 (discount 500 -> net 20798)
(9,  5, 1, 18999.00),
(9,  3, 1, 2299.00),
-- Order 10 (Aarav): 2799 + 999 = 3798
(10, 11, 1, 2799.00),
(10, 10, 1, 999.00),
-- Order 11 (Rohan - Shipped): 6999
(11, 4, 1, 6999.00),
-- Order 12 (Meera - Confirmed): 2199 + 899 = 3098 (discount 150 -> net 2948)
(12, 7, 1, 2199.00),
(12, 8, 1, 899.00),
-- Order 13 (Arjun - Pending): 3299
(13, 9, 1, 3299.00),
-- Order 14 (Vikram): 4499 + 2799 = 7298
(14, 1, 1, 4499.00),
(14, 11, 1, 2799.00);

-- 6. Payments
INSERT INTO payments (order_id, payment_method, payment_status, amount_paid, paid_at, transaction_ref) VALUES
(1,  'UPI',         'Paid',     5898.00,  '2026-08-05 11:21:00+05:30', 'TXN-UPI-88001'),
(2,  'Credit Card', 'Paid',     7998.00,  '2026-08-12 15:11:00+05:30', 'TXN-CC-88002'),
(3,  'Debit Card',  'Paid',     4897.00,  '2026-08-21 19:06:00+05:30', 'TXN-DC-88003'),
(4,  'Net Banking', 'Paid',     19498.00, '2026-09-03 10:02:00+05:30', 'TXN-NB-88004'),
(5,  'UPI',         'Paid',     4498.00,  '2026-09-11 13:46:00+05:30', 'TXN-UPI-88005'),
(6,  'UPI',         'Refunded', 2799.00,  '2026-09-18 16:31:00+05:30', 'TXN-UPI-88006'),
(7,  'Credit Card', 'Paid',     5698.00,  '2026-10-02 09:31:00+05:30', 'TXN-CC-88007'),
(8,  'COD',         'Paid',     3798.00,  '2026-10-14 16:00:00+05:30', 'TXN-COD-88008'),
(9,  'Net Banking', 'Paid',     20798.00, '2026-10-19 17:52:00+05:30', 'TXN-NB-88009'),
(10, 'UPI',         'Paid',     3798.00,  '2026-11-01 12:11:00+05:30', 'TXN-UPI-88010'),
(11, 'Credit Card', 'Paid',     6999.00,  '2026-11-09 18:26:00+05:30', 'TXN-CC-88011'),
(12, 'UPI',         'Paid',     2948.00,  '2026-11-15 11:41:00+05:30', 'TXN-UPI-88012'),
(13, 'UPI',         'Failed',   0.00,     NULL,                        'TXN-UPI-88013'),
(14, 'Debit Card',  'Paid',     7298.00,  '2026-11-24 10:56:00+05:30', 'TXN-DC-88014');

-- 7. Shipments (Orders 1-5, 7-12, 14)
INSERT INTO shipments (order_id, carrier, tracking_number, shipment_status, shipped_at, delivered_at) VALUES
(1,  'Delhivery',   'DLV-90001', 'Delivered',  '2026-08-06 09:00:00+05:30', '2026-08-08 16:40:00+05:30'),
(2,  'BlueDart',    'BDT-90002', 'Delivered',  '2026-08-13 10:30:00+05:30', '2026-08-15 14:20:00+05:30'),
(3,  'Delhivery',   'DLV-90003', 'Delivered',  '2026-08-22 11:00:00+05:30', '2026-08-25 18:15:00+05:30'),
(4,  'BlueDart',    'BDT-90004', 'Delivered',  '2026-09-04 08:45:00+05:30', '2026-09-06 13:10:00+05:30'),
(5,  'Xpressbees',  'XPB-90005', 'Delivered',  '2026-09-12 09:20:00+05:30', '2026-09-15 17:05:00+05:30'),
(7,  'BlueDart',    'BDT-90007', 'Delivered',  '2026-10-03 10:00:00+05:30', '2026-10-05 15:30:00+05:30'),
(8,  'Delhivery',   'DLV-90008', 'Delivered',  '2026-10-11 12:00:00+05:30', '2026-10-14 16:00:00+05:30'),
(9,  'BlueDart',    'BDT-90009', 'Delivered',  '2026-10-20 09:15:00+05:30', '2026-10-22 14:50:00+05:30'),
(10, 'Xpressbees',  'XPB-90010', 'Delivered',  '2026-11-02 10:40:00+05:30', '2026-11-04 19:00:00+05:30'),
(11, 'BlueDart',    'BDT-90011', 'In Transit', '2026-11-10 11:30:00+05:30', NULL),
(12, 'Delhivery',   'DLV-90012', 'Preparing',  NULL,                        NULL),
(14, 'BlueDart',    'BDT-90014', 'Delivered',  '2026-11-25 09:00:00+05:30', '2026-11-27 12:30:00+05:30');

-- 8. Reviews
INSERT INTO reviews (product_id, customer_id, rating, review_comment, created_at) VALUES
(1, 1, 5, 'Tactile switches and solid aluminum frame.', '2026-08-10 18:00:00+05:30'),
(1, 2, 5, 'Compact 75% layout fits cleanly on my desk.', '2026-10-07 11:20:00+05:30'),
(1, 7, 4, 'Great typing feel, slightly loud for calls.', '2026-11-29 14:15:00+05:30'),
(2, 1, 4, 'Comfortable grip for long coding sessions.', '2026-08-10 18:10:00+05:30'),
(2, 6, 5, 'Battery lasts weeks on a single charge.', '2026-10-16 09:50:00+05:30'),
(4, 2, 5, 'ANC blocks office chatter effectively.', '2026-08-18 20:30:00+05:30'),
(5, 1, 5, 'Sharp QHD text clarity and minimal bezel.', '2026-09-09 16:00:00+05:30'),
(5, 7, 5, 'Accurate colors straight out of the box.', '2026-10-25 13:05:00+05:30'),
(3, 4, 4, 'Reliable HDMI and PD passthrough.', '2026-09-18 10:40:00+05:30'),
(9, 3, 4, 'Sturdy zippers and well-padded laptop sleeve.', '2026-08-28 21:00:00+05:30');

-- Synchronize PostgreSQL sequences after explicit ID inserts
SELECT setval(pg_get_serial_sequence('customers', 'customer_id'),   COALESCE(MAX(customer_id), 1))   FROM customers;
SELECT setval(pg_get_serial_sequence('categories', 'category_id'),  COALESCE(MAX(category_id), 1))  FROM categories;
SELECT setval(pg_get_serial_sequence('products', 'product_id'),     COALESCE(MAX(product_id), 1))    FROM products;
SELECT setval(pg_get_serial_sequence('orders', 'order_id'),         COALESCE(MAX(order_id), 1))      FROM orders;
SELECT setval(pg_get_serial_sequence('order_items', 'order_item_id'),COALESCE(MAX(order_item_id),1)) FROM order_items;
SELECT setval(pg_get_serial_sequence('payments', 'payment_id'),     COALESCE(MAX(payment_id), 1))    FROM payments;
SELECT setval(pg_get_serial_sequence('shipments', 'shipment_id'),   COALESCE(MAX(shipment_id), 1))   FROM shipments;
SELECT setval(pg_get_serial_sequence('reviews', 'review_id'),       COALESCE(MAX(review_id), 1))     FROM reviews;

COMMIT;
