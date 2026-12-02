
-- ======================================================
-- DSC5003 Olist Database Project
-- Index Optimization
-- Member A
-- ======================================================

USE olist_db;

-- Composite index for order status and purchase date.
-- Supports filtering and sorting in Q01.

CREATE INDEX IF NOT EXISTS idx_orders_status_date
ON orders (order_status, order_purchase_timestamp);

-- Verify index definition
SHOW INDEX FROM orders;
