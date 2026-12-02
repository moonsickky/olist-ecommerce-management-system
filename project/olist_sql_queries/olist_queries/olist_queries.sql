USE olist_db;
SHOW TABLES;
SELECT COUNT(*) AS order_count FROM orders;

-- Core Functions and Query Requirements
-- Q01. Order Search and Details
-- 1. Order Filtering
-- `NULL` means that the corresponding condition is skipped. The example below filters by order ID only.
SET @filter_order_id='35a972d7f8436f405b56e36add1a7140';
SET @filter_customer_id=NULL;
SET @filter_start_date=NULL;
SET @filter_end_date=NULL;
SET @filter_order_status=NULL;
SELECT
    order_id,
    customer_id,
    order_purchase_timestamp,
    order_status,
    order_estimated_delivery_date
FROM orders
WHERE (@filter_order_id IS NULL OR order_id=@filter_order_id)
  AND (@filter_customer_id IS NULL OR customer_id=@filter_customer_id)
  AND (@filter_start_date IS NULL OR order_purchase_timestamp>=@filter_start_date)
  AND (@filter_end_date IS NULL
       OR order_purchase_timestamp < DATE_ADD(@filter_end_date, INTERVAL 1 DAY))
  AND (@filter_order_status IS NULL OR order_status=@filter_order_status)
ORDER BY order_purchase_timestamp DESC, order_id
LIMIT 20 OFFSET 0;

-- 2. Order Details
-- Select an order from the order list and use its `order_id`. When testing manually in MariaDB, change only the relevant order ID to switch the entire set of order details.
SET @detail_order_id='35a972d7f8436f405b56e36add1a7140';
-- 2.1 Product and Seller Details
SELECT
    order_item_id,
    product_id,
    seller_id,
    price,
    freight_value
FROM order_items
WHERE order_id=@detail_order_id
ORDER BY order_item_id;

-- 2.2 Separate Summaries of Product Amount and Freight
SELECT
    order_id,
    SUM(price) AS total_product_amount,
    SUM(freight_value) AS total_freight_amount
FROM order_items
WHERE order_id=@detail_order_id
GROUP BY order_id;

-- 2.3 Payment Records
SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM payments
WHERE order_id=@detail_order_id
ORDER BY payment_sequential;

-- 2.4 Delivery Information
SELECT
    order_id,
    order_status,
    order_estimated_delivery_date,
    order_delivered_customer_date
FROM orders
WHERE order_id=@detail_order_id;

-- 2.5 Reviews
SELECT
    order_id,
    review_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date
FROM reviews
WHERE order_id=@detail_order_id
ORDER BY review_creation_date DESC, review_id;

-- 3. Demo of Order Status Correction
SET @demo_order_id='10a045cdf6a5650c21e9cfeb60384c16';
SET @demo_old_status='canceled';
SET @demo_new_status='processing';
-- Copy the order to a temporary demo table and check its status before correction.
DROP TEMPORARY TABLE IF EXISTS order_status_demo;
CREATE TEMPORARY TABLE order_status_demo AS
SELECT order_id, order_status
FROM orders
WHERE order_id=@demo_order_id;
SELECT order_id, order_status
FROM order_status_demo
WHERE order_id=@demo_order_id;
-- Update the status in the temporary demo table and check the corrected status.
UPDATE order_status_demo
SET order_status=@demo_new_status
WHERE order_id=@demo_order_id AND order_status=@demo_old_status;
SELECT order_id, order_status
FROM order_status_demo
WHERE order_id=@demo_order_id;
-- Verify the status of the original order.
SELECT order_id, order_status
FROM orders
WHERE order_id=@demo_order_id;



-- Q03. Customer Information
-- 1. List Customers by Location
-- Select a state first. You can then narrow the results by city. Each row represents one customer. Select a customer and use that row's `customer_id` to look up the customer's details.
SET @browse_state='SP';
SET @browse_city=NULL;
SELECT c.customer_id, c.customer_zip_code_prefix, c.customer_city, c.customer_state
FROM customers AS c
WHERE c.customer_state=@browse_state
  AND (@browse_city IS NULL OR c.customer_city=@browse_city)
ORDER BY c.customer_city, c.customer_id
LIMIT 20 OFFSET 0;

-- 2. Look Up Customer Details and the Number of Associated Orders by `customer_id`
SET @customer_id='898b7fee99c4e42170ab69ba59be0a8b';
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    c.customer_state,
    (SELECT COUNT(DISTINCT o.order_id)
     FROM customers AS related
     JOIN orders AS o ON o.customer_id=related.customer_id
     WHERE related.customer_unique_id=c.customer_unique_id) AS order_count
FROM customers AS c
WHERE c.customer_id=@customer_id;

-- 3. List All Associated Orders by `customer_unique_id`
SET @customer_unique_id='24ac2b4327e25baf39f2119e4228976a';
SELECT
    o.order_id,
    o.customer_id,
    o.order_purchase_timestamp,
    o.order_status,
    o.order_estimated_delivery_date
FROM customers AS c
JOIN orders AS o ON o.customer_id=c.customer_id
WHERE c.customer_unique_id=@customer_unique_id
ORDER BY o.order_purchase_timestamp DESC, o.order_id;



-- Q04. Seller Information
-- 1. Look Up Seller Details and the Number of Associated Orders by Seller ID
-- Count associated orders by distinct `order_id`. Multiple items in the same order count as one order.
SET @seller_id='9f505651f4a6abe901a56cdc21508025';
SELECT
    s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state,
    (SELECT COUNT(DISTINCT oi.order_id)
     FROM order_items AS oi
     WHERE oi.seller_id=s.seller_id) AS order_count
FROM sellers AS s
WHERE s.seller_id=@seller_id;

-- 2. Browse Sellers by Location
-- A state is required; a city is optional. Set the city to `NULL` to browse sellers in the selected state. Each row represents one seller. Select a seller and use the `seller_id` to look up the seller's details.
SET @browse_state='SP';
SET @browse_city=NULL;
SELECT
    s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state
FROM sellers AS s
WHERE s.seller_state=@browse_state
  AND (@browse_city IS NULL OR s.seller_city=@browse_city)
ORDER BY s.seller_city, s.seller_id
LIMIT 20 OFFSET 0;

-- 3. Count and Rank Sellers by State or City
-- 'state' ranks sellers by state; 'city' ranks sellers by city.
-- For city rankings, set the state to `NULL` to rank cities nationwide, or set it to 'SP' to rank cities within São Paulo state.
SET @distribution_level = 'state';
SET @distribution_state = NULL;
WITH regional_counts AS (SELECT s.seller_state,
    CASE WHEN @distribution_level = 'city' THEN s.seller_city END AS seller_city,
    COUNT(DISTINCT s.seller_id) AS seller_count
    FROM sellers AS s
    WHERE @distribution_level = 'state'
       OR @distribution_state IS NULL
       OR s.seller_state = @distribution_state
    GROUP BY s.seller_state,
        CASE WHEN @distribution_level = 'city' THEN s.seller_city END)
SELECT seller_state,
    seller_city,
    seller_count,
    DENSE_RANK() OVER (ORDER BY seller_count DESC) AS seller_rank
FROM regional_counts
ORDER BY seller_rank, seller_state, seller_city;



-- Q05. Product Information
-- `NULL` means that the corresponding filter condition is skipped.
SET @product_id = 'd04857e7b4b708ee8b8b9921163edba3';
SET @category = NULL;
SET @min_weight_g = NULL;
SET @max_weight_g = NULL;
SET @min_length_cm = NULL;
SET @max_length_cm = NULL;
SET @min_width_cm = NULL;
SET @max_width_cm = NULL;
SET @min_height_cm = NULL;
SET @max_height_cm = NULL;
SELECT p.product_id,
    p.product_category_name AS category_original,
    COALESCE(NULLIF(pc.product_category_name_english, ''),
        p.product_category_name) AS category_display,
    p.product_name_lenght AS product_name_length,
    p.product_description_lenght AS product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_width_cm,
    p.product_height_cm
FROM products AS p
LEFT JOIN product_categories AS pc ON pc.product_category_name = p.product_category_name
WHERE (@product_id IS NULL OR p.product_id = @product_id)
  AND (@category IS NULL OR p.product_category_name = @category)
  AND (@min_weight_g IS NULL OR p.product_weight_g >= @min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g <= @max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm >= @min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm <= @max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm >= @min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm <= @max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm >= @min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm <= @max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;



-- Q06. Sales Summary and Trends
-- Granularity: 'summary' gives a summary for the selected period; 'day', 'week', and 'month' group results by day, week, and month.
-- Set the customer state to `NULL` to include all states.
-- If the order status is `NULL`, canceled orders are excluded by default. If a specific status is provided, only orders with that status are included.
SET @start_date = '2018-08-28';
SET @end_date = '2018-08-29';
SET @granularity = 'summary';
SET @customer_state = NULL;
SET @order_status = NULL;
WITH selected_orders AS (SELECT o.order_id,
    CASE @granularity
        WHEN 'day' THEN DATE(o.order_purchase_timestamp)
        WHEN 'week' THEN DATE_SUB(DATE(o.order_purchase_timestamp),
            INTERVAL WEEKDAY(o.order_purchase_timestamp) DAY)
        WHEN 'month' THEN CAST(DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS DATE)
        ELSE NULL
    END AS period_start
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id = o.customer_id
    WHERE o.order_purchase_timestamp >= @start_date
      AND o.order_purchase_timestamp < DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@customer_state IS NULL OR c.customer_state = @customer_state)
      AND ((@order_status IS NULL AND o.order_status <> 'canceled')
           OR o.order_status = @order_status))
SELECT so.period_start,
    COUNT(DISTINCT so.order_id) AS order_count,
    COUNT(oi.order_item_id) AS items_sold,
    COALESCE(SUM(oi.price), 0) AS product_sales,
    COALESCE(SUM(oi.freight_value), 0) AS total_freight,
    ROUND(COALESCE(SUM(oi.price), 0) / NULLIF(COUNT(DISTINCT so.order_id), 0), 2)
        AS avg_product_amount_per_order
FROM selected_orders AS so
LEFT JOIN order_items AS oi ON oi.order_id = so.order_id
GROUP BY so.period_start
ORDER BY so.period_start;



-- Q11. Fulfillment Performance
-- Filter by order purchase date. Both the start and end dates are inclusive.
-- Set the customer state to `NULL` to include all states, or enter 'SP' to include only São Paulo state.
-- 'overall' gives an overall summary; 'state' groups results by the customer's state.
SET @start_date='2018-07-01';
SET @end_date='2018-08-31';
SET @customer_state=NULL;
SET @group_by='overall';
-- 1. Fulfillment Summary and Number of Undelivered Orders
WITH selected_orders AS (SELECT
    CASE WHEN @group_by='state' THEN c.customer_state END AS customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_estimated_delivery_date,
    o.order_delivered_customer_date,
    (o.order_status='delivered'
     AND o.order_estimated_delivery_date IS NOT NULL
     AND o.order_delivered_customer_date IS NOT NULL) AS is_valid_delivery
FROM orders AS o
LEFT JOIN customers AS c
    ON c.customer_id=o.customer_id
WHERE o.order_purchase_timestamp>=@start_date
  AND o.order_purchase_timestamp < DATE_ADD(@end_date, INTERVAL 1 DAY)
  AND (@customer_state IS NULL OR c.customer_state=@customer_state))
SELECT CASE WHEN @group_by='overall' THEN 'Total' ELSE customer_state END AS customer_state,
    COUNT(CASE WHEN is_valid_delivery THEN 1 END) AS valid_delivered_order_count,
    COUNT(CASE WHEN is_valid_delivery AND order_delivered_customer_date<=order_estimated_delivery_date THEN 1 END) AS on_time_order_count,
    COUNT(CASE WHEN is_valid_delivery AND order_delivered_customer_date>order_estimated_delivery_date THEN 1 END) AS late_order_count,
    COUNT(CASE WHEN order_status<>'delivered' THEN 1 END) AS undelivered_order_count,
    ROUND(100.0 * COUNT(CASE WHEN is_valid_delivery AND order_delivered_customer_date>order_estimated_delivery_date THEN 1 END) / NULLIF(COUNT(CASE WHEN is_valid_delivery THEN 1 END), 0), 2) AS late_order_pct,
    ROUND(AVG(CASE WHEN is_valid_delivery THEN TIMESTAMPDIFF(SECOND, order_purchase_timestamp, order_delivered_customer_date )END) / 86400.0, 2) AS avg_fulfillment_days
FROM selected_orders
GROUP BY customer_state
ORDER BY customer_state;

-- 2. Delayed Order Details
-- List the most delayed orders first.
SELECT o.order_id,
    c.customer_state,
    o.order_estimated_delivery_date,
    o.order_delivered_customer_date,
    ROUND(TIMESTAMPDIFF(SECOND,
        o.order_estimated_delivery_date,
        o.order_delivered_customer_date) / 86400.0, 2) AS delay_days
FROM orders AS o
LEFT JOIN customers AS c
    ON c.customer_id=o.customer_id
WHERE o.order_purchase_timestamp>=@start_date
  AND o.order_purchase_timestamp < DATE_ADD(@end_date, INTERVAL 1 DAY)
  AND (@customer_state IS NULL OR c.customer_state=@customer_state)
  AND o.order_status='delivered'
  AND o.order_estimated_delivery_date IS NOT NULL
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date>o.order_estimated_delivery_date
ORDER BY TIMESTAMPDIFF(SECOND,
    o.order_estimated_delivery_date,
    o.order_delivered_customer_date) DESC,
    o.order_id
LIMIT 20 OFFSET 0;

-- 3. Undelivered Order Details
-- List the most recently placed orders first.
SELECT o.order_id,
    c.customer_state,
    o.order_purchase_timestamp,
    o.order_status,
    o.order_estimated_delivery_date
FROM orders AS o
LEFT JOIN customers AS c
    ON c.customer_id=o.customer_id
WHERE o.order_purchase_timestamp>=@start_date
  AND o.order_purchase_timestamp < DATE_ADD(@end_date, INTERVAL 1 DAY)
  AND (@customer_state IS NULL OR c.customer_state=@customer_state)
  AND o.order_status<>'delivered'
ORDER BY o.order_purchase_timestamp DESC, o.order_id
LIMIT 20 OFFSET 0;



-- Q09. Seller Performance
-- Both the start and end dates are inclusive.
-- Set the seller state to `NULL` to rank sellers nationwide among those with matching orders.
-- Set the seller ID to `NULL` to display the leaderboard. Enter a seller ID to display that seller's rank.
-- 'sales' ranks sellers by merchandise sales; 'orders' ranks them by the number of associated orders.
SET @start_date='2018-07-01';
SET @end_date='2018-08-31';
SET @seller_id=NULL;
SET @seller_state=NULL;
SET @rank_by='sales';
WITH seller_totals AS (SELECT s.seller_id,
    s.seller_state,
    SUM(oi.price) AS product_sales,
    COUNT(DISTINCT oi.order_id) AS order_count
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id=oi.order_id
JOIN sellers AS s
    ON s.seller_id=oi.seller_id
WHERE o.order_purchase_timestamp>=@start_date
  AND o.order_purchase_timestamp < DATE_ADD(@end_date, INTERVAL 1 DAY)
  AND (@seller_state IS NULL OR s.seller_state=@seller_state)
GROUP BY s.seller_id, s.seller_state),
ranked_sellers AS (SELECT seller_id,
    seller_state,
    product_sales,
    order_count,
    DENSE_RANK() OVER (ORDER BY CASE
        WHEN @rank_by='orders' THEN order_count
        ELSE product_sales
    END DESC) AS seller_rank
FROM seller_totals)
SELECT seller_id,
    seller_state,
    product_sales,
    order_count,
    seller_rank
FROM ranked_sellers
WHERE (@seller_id IS NULL OR seller_id=@seller_id)
ORDER BY seller_rank, seller_id
LIMIT 20 OFFSET 0;
