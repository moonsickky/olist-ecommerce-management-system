USE olist_db;
-- Uniformly set the sorting rule for the test connection, making it consistent with orders.order_id
SET NAMES utf8mb4 COLLATE utf8mb4_general_ci;

-- Q01-1 Order Inquiry and Details
-- Test 1: Filter only by order ID, and set other conditions to NULL
-- Expected: Return 1 row, and the order ID should match the input value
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
  AND (@filter_end_date IS NULL OR order_purchase_timestamp < DATE_ADD(@filter_end_date, INTERVAL 1 DAY))
  AND (@filter_order_status IS NULL OR order_status=@filter_order_status)
ORDER BY order_purchase_timestamp DESC, order_id
LIMIT 20 OFFSET 0;

-- Q01-2 Order Details
-- Test: Use the order ID returned in Q01-1 to query the details
-- Expectation: All the details belong to this order. The total amount of goods and the shipping fee are respectively consistent with the total of the details.
SET @detail_order_id='35a972d7f8436f405b56e36add1a7140';
-- 2.1 Query product and seller details
SELECT
    order_item_id,
    product_id,
    seller_id,
    price,
    freight_value
FROM order_items
WHERE order_id=@detail_order_id
ORDER BY order_item_id;
-- 2.2 Summarize the total amount of goods and shipping fees separately
SELECT
    order_id,
    SUM(price) AS total_product_amount,
    SUM(freight_value) AS total_freight_amount
FROM order_items
WHERE order_id=@detail_order_id
GROUP BY order_id;
-- 2.3 Query Payment Records
SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
FROM payments
WHERE order_id=@detail_order_id
ORDER BY payment_sequential;
-- 2.4 Query Delivery Time
SELECT
    order_id,
    order_status,
    order_estimated_delivery_date,
    order_delivered_customer_date
FROM orders
WHERE order_id=@detail_order_id;
-- 2.5 Query Reviews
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

-- Q01-3 Order Status Correction Demonstration
-- Expectation: The status of the temporary table changes from "canceled" to "processing", while the original order remains "canceled"
SET @demo_order_id='10a045cdf6a5650c21e9cfeb60384c16';
SET @demo_old_status='canceled';
SET @demo_new_status='processing';
-- Copy the order to the temporary demo table
DROP TEMPORARY TABLE IF EXISTS order_status_demo;
CREATE TEMPORARY TABLE order_status_demo AS
SELECT order_id, order_status
FROM orders
WHERE order_id=@demo_order_id;
-- 1. Check the status before the correction. The expected outcome is "canceled".
SELECT order_id, order_status
FROM order_status_demo
WHERE order_id=@demo_order_id;
-- 2. Correct the status of the temporary table, expecting to update 1 row
UPDATE order_status_demo
SET order_status=@demo_new_status
WHERE order_id=@demo_order_id AND order_status=@demo_old_status;
-- 3. Check the corrected status. The expected status is "processing".
SELECT order_id, order_status
FROM order_status_demo
WHERE order_id=@demo_order_id;
-- 4. Verify the status of the original order. It is expected to remain "canceled".
SELECT order_id, order_status
FROM orders
WHERE order_id=@demo_order_id;




-- Q03. Customer Information Query
-- Q03-1 Browse Customer List by Region
-- Test 1: Filter by Continent
-- Expectation: Only return customers from the SP state, sorted by city and customer ID, with a maximum of 20 items
SET @browse_state='SP';
SET @browse_city=NULL;
SELECT c.customer_id, c.customer_zip_code_prefix, c.customer_city, c.customer_state
FROM customers AS c
WHERE c.customer_state=@browse_state
  AND (@browse_city IS NULL OR c.customer_city=@browse_city)
ORDER BY c.customer_city, c.customer_id
LIMIT 20 OFFSET 0;
-- Test 2: Filtering by both state and city simultaneously
-- Expectation: Only return customers from the SP state and the Sao Paulo city, sorted by customer ID in ascending order, with a maximum of 20 records.
SET @browse_state='SP';
SET @browse_city='sao paulo';
SELECT c.customer_id, c.customer_zip_code_prefix, c.customer_city, c.customer_state
FROM customers AS c
WHERE c.customer_state=@browse_state
  AND (@browse_city IS NULL OR c.customer_city=@browse_city)
ORDER BY c.customer_city, c.customer_id
LIMIT 20 OFFSET 0;
-- Test 3: Fill in only the city, leave the state blank.
-- Expectation: The state is a mandatory filtering condition, and the result will be 0 records.
SET @browse_state=NULL;
SET @browse_city='sao paulo';
SELECT c.customer_id, c.customer_zip_code_prefix, c.customer_city, c.customer_state
FROM customers AS c
WHERE c.customer_state=@browse_state
  AND (@browse_city IS NULL OR c.customer_city=@browse_city)
ORDER BY c.customer_city, c.customer_id
LIMIT 20 OFFSET 0;

-- Q03-2 View customer information and total number of associated orders based on customer_id
-- Test 1: Use the customer ID returned by Q01
-- Expectation: Return 1 piece of customer information, the customer ID matches the input, and the number of associated orders is at least 1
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
-- Test 2: Using a non-existent customer ID
-- Expectation: Returns 0 customer records
SET @customer_id='00000000000000000000000000000000';
SELECT c.customer_id,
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

-- Q03-3 List all specific related orders based on customer_unique_id
-- Test 1: Query the associated orders of known customers
-- Expectation: Return 1 order, which is consistent with the order_count in Q03-2, and the order ID is the same as that in Q01-1
SET @customer_unique_id='24ac2b4327e25baf39f2119e4228976a';
SELECT o.order_id,
    o.customer_id,
    o.order_purchase_timestamp,
    o.order_status,
    o.order_estimated_delivery_date
FROM customers AS c
JOIN orders AS o ON o.customer_id=c.customer_id
WHERE c.customer_unique_id=@customer_unique_id
ORDER BY o.order_purchase_timestamp DESC, o.order_id;
-- Test 2: Query the associated orders of non-existent customers
-- Expectation: Return 0 orders
SET @customer_unique_id='00000000000000000000000000000000';
SELECT o.order_id,
    o.customer_id,
    o.order_purchase_timestamp,
    o.order_status,
    o.order_estimated_delivery_date
FROM customers AS c
JOIN orders AS o ON o.customer_id=c.customer_id
WHERE c.customer_unique_id=@customer_unique_id
ORDER BY o.order_purchase_timestamp DESC, o.order_id;




-- Q04 Seller Information Query
-- Q04-1 Retrieve seller information and the number of associated orders based on the seller ID
-- Test 1: Query the seller information in the Q01-2 product details
-- Expectation: Return 1 seller record, the seller ID matches the input, and the number of associated orders is at least 1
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
-- Test 2: Query an inexistent seller ID
-- Expectation: The query executes normally and returns 0 seller records
SET @seller_id='00000000000000000000000000000000';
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

-- Q04-2 Browse the list of sellers by region
-- Test 1: Select only the state
-- Expectation: The first page will display a maximum of 20 items, and all the sellers belong to the SP state.
SET @browse_state='SP';
SET @browse_city=NULL;
SELECT s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state
FROM sellers AS s
WHERE s.seller_state=@browse_state
  AND (@browse_city IS NULL OR s.seller_city=@browse_city)
ORDER BY s.seller_city, s.seller_id
LIMIT 20 OFFSET 0;
-- Test 2: Select the state first, then select the city
-- Expectation: The first page will display a maximum of 20 results. All the sellers belong to the Sao Paulo city in the SP state.
SET @browse_state='SP';
SET @browse_city='sao paulo';
SELECT s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state
FROM sellers AS s
WHERE s.seller_state=@browse_state
  AND (@browse_city IS NULL OR s.seller_city=@browse_city)
ORDER BY s.seller_city, s.seller_id
LIMIT 20 OFFSET 0;

-- Q04-3 Count the number of sellers by state or city and rank them
-- Test 1: Rank by state
-- Expectation: Each state has one row, with seller_city being NULL, and ranked from the highest number of sellers to the lowest.
SET @distribution_level='state';
SET @distribution_state=NULL;
WITH regional_counts AS (SELECT s.seller_state,
    CASE WHEN @distribution_level='city' THEN s.seller_city END AS seller_city,
    COUNT(DISTINCT s.seller_id) AS seller_count
    FROM sellers AS s
    WHERE (@distribution_level='state' OR @distribution_state IS NULL
        OR s.seller_state=@distribution_state)
    GROUP BY s.seller_state,
        CASE WHEN @distribution_level='city' THEN s.seller_city END)
SELECT seller_state,
    seller_city,
    seller_count,
    DENSE_RANK() OVER (ORDER BY seller_count DESC) AS seller_rank
FROM regional_counts
ORDER BY seller_rank, seller_state, seller_city;
-- Test 2: Based on the ranking of cities across the country
-- Expectation: Summarized by combining states and cities, multiple cities from different states will participate in the ranking together
SET @distribution_level='city';
SET @distribution_state=NULL;
WITH regional_counts AS (SELECT s.seller_state,
    CASE WHEN @distribution_level='city' THEN s.seller_city END AS seller_city,
    COUNT(DISTINCT s.seller_id) AS seller_count
    FROM sellers AS s
    WHERE (@distribution_level='state' OR @distribution_state IS NULL
        OR s.seller_state=@distribution_state)
    GROUP BY s.seller_state,
        CASE WHEN @distribution_level='city' THEN s.seller_city END)
SELECT seller_state,
    seller_city,
    seller_count,
    DENSE_RANK() OVER (ORDER BY seller_count DESC) AS seller_rank
FROM regional_counts
ORDER BY seller_rank, seller_state, seller_city;
-- Test 3: Ranking by cities within SP state
-- Expectation: Only return the cities in the SP state, and the ranking starts from 1
SET @distribution_level='city';
SET @distribution_state='SP';
WITH regional_counts AS (SELECT s.seller_state,
    CASE WHEN @distribution_level='city' THEN s.seller_city END AS seller_city,
    COUNT(DISTINCT s.seller_id) AS seller_count
    FROM sellers AS s
    WHERE (@distribution_level='state' OR @distribution_state IS NULL
        OR s.seller_state=@distribution_state)
    GROUP BY s.seller_state,
        CASE WHEN @distribution_level='city' THEN s.seller_city END)
SELECT seller_state,
    seller_city,
    seller_count,
    DENSE_RANK() OVER (ORDER BY seller_count DESC) AS seller_rank
FROM regional_counts
ORDER BY seller_rank, seller_state, seller_city;




-- Q05 Product Information Query
-- Test 1: Query only by product ID
-- Expected result: Return 1 record, the product ID matches the input.
SET @product_id='d04857e7b4b708ee8b8b9921163edba3';
SET @category=NULL;
SET @min_weight_g=NULL;
SET @max_weight_g=NULL;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Q05 Test 2: Category matching, weight equal to upper/lower limit
-- Expected result: Return 1 product record, with the original category as "informatica_acessorios" and weight of 450 grams
SET @product_id='d04857e7b4b708ee8b8b9921163edba3';
SET @category='informatica_acessorios';
SET @min_weight_g=450;
SET @max_weight_g=450;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Test 2: Category matching, weight equal to the upper and lower limits
-- Expectation: Return 1 product record, with the original category being informatica_acessorios and the weight being 450 grams
SET @product_id='d04857e7b4b708ee8b8b9921163edba3';
SET @category='informatica_acessorios';
SET @min_weight_g=450;
SET @max_weight_g=450;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Test 3: Cross-category filtering by weight range
-- Expectation: Return multiple items with weights ranging from 400 to 500 grams, including the boundaries
-- Display the first page in ascending order by item ID, with a maximum of 20 items returned
SET @product_id=NULL;
SET @category=NULL;
SET @min_weight_g=400;
SET @max_weight_g=500;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Test 4: Filtering by product length range
-- Expectation: At most 20 items will be returned, with lengths ranging from 16 to 20 centimeters, including the boundaries.
SET @product_id=NULL;
SET @category=NULL;
SET @min_weight_g=NULL;
SET @max_weight_g=NULL;
SET @min_length_cm=16;
SET @max_length_cm=20;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Test 5: Filtering by product width range
-- Expectation: At most 20 items will be returned, with widths ranging from 15 to 20 centimeters, including the boundaries.
SET @product_id=NULL;
SET @category=NULL;
SET @min_weight_g=NULL;
SET @max_weight_g=NULL;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=15;
SET @max_width_cm=20;
SET @min_height_cm=NULL;
SET @max_height_cm=NULL;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;
-- Test 6: Filtering by product height range
-- Expectation: At most 20 results will be returned, with heights ranging from 4 to 8 centimeters, including the boundaries.
SET @product_id=NULL;
SET @category=NULL;
SET @min_weight_g=NULL;
SET @max_weight_g=NULL;
SET @min_length_cm=NULL;
SET @max_length_cm=NULL;
SET @min_width_cm=NULL;
SET @max_width_cm=NULL;
SET @min_height_cm=4;
SET @max_height_cm=8;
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
LEFT JOIN product_categories AS pc
    ON pc.product_category_name=p.product_category_name
WHERE (@product_id IS NULL OR p.product_id=@product_id)
  AND (@category IS NULL OR p.product_category_name=@category)
  AND (@min_weight_g IS NULL OR p.product_weight_g>=@min_weight_g)
  AND (@max_weight_g IS NULL OR p.product_weight_g<=@max_weight_g)
  AND (@min_length_cm IS NULL OR p.product_length_cm>=@min_length_cm)
  AND (@max_length_cm IS NULL OR p.product_length_cm<=@max_length_cm)
  AND (@min_width_cm IS NULL OR p.product_width_cm>=@min_width_cm)
  AND (@max_width_cm IS NULL OR p.product_width_cm<=@max_width_cm)
  AND (@min_height_cm IS NULL OR p.product_height_cm>=@min_height_cm)
  AND (@max_height_cm IS NULL OR p.product_height_cm<=@max_height_cm)
ORDER BY p.product_id
LIMIT 20 OFFSET 0;




-- Q06 Sales Summary and Trends
-- Test 1: Sales Summary within a Given Range
-- Expected Result: Returns 1 row of summary, with period_start set to NULL, and counts the non-canceled orders placed on August 28th and 29th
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
-- Test 2: Daily summary of sales
-- Expectation: On August 28th and 29th, each should return 1 row. The total of order quantity, sold items, sales amount, and freight will be consistent with Test 1.
SET @start_date = '2018-08-28';
SET @end_date = '2018-08-29';
SET @granularity = 'day';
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
-- Test 3: Summarize sales every 7 days starting from the selected start date (from 2018-07-29 to 2018-08-12)
-- Expectation: The starting point of each group with matching orders is 2018-07-29, 2018-08-05, and 2018-08-12. The last group only counts 8-12.
SET @start_date = '2018-07-29';
SET @end_date = '2018-08-12';
SET @granularity = 'week';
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
-- Test 4: Monthly summary of sales (from 2018-07-29 to 2018-08-12)
-- Expectation: The result should return 2 rows, with period_start being 2018-07-01 and 2018-08-01 respectively. The total of order quantity, sold items, sales amount and freight should be consistent with Test 3.
SET @start_date = '2018-07-29';
SET @end_date = '2018-08-12';
SET @granularity = 'month';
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
-- Test 5: Filtered sales summary by SP state (from 2018-08-28 to 2018-08-29)
-- Expectation: Returns 1 row, with period_start being NULL; Among the 48 orders in the same period for the SP state, 5 were cancelled, and the total number of orders is 43.
SET @start_date = '2018-08-28';
SET @end_date = '2018-08-29';
SET @granularity = 'summary';
SET @customer_state = 'SP';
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
-- Test 6: Only count cancelled orders (from 2018-08-28 to 2018-08-29)
-- Expectation: Return 1 row, with period_start being NULL and the order count being 8.
SET @start_date = '2018-08-28';
SET @end_date = '2018-08-29';
SET @granularity = 'summary';
SET @customer_state = NULL;
SET @order_status = 'canceled';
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
-- Test 7: Simultaneously filter SP state and cancelled status (from 2018-08-28 to 2018-08-29)
-- Expectation: Return 1 row, with period_start being NULL and the order count being 5.
SET @start_date = '2018-08-28';
SET @end_date = '2018-08-29';
SET @granularity = 'summary';
SET @customer_state = 'SP';
SET @order_status = 'canceled';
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
-- Test 8: The start and end dates are the same (2018-08-29)
-- Expectation: Return 1 row, with period_start being NULL, and all other indicators being consistent with the row on August 29th of Test 2.
SET @start_date = '2018-08-29';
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



-- Q11 Performance of Contract Fulfillment
-- Q11-1 View Fulfillment Summary
-- Test 1: Overall Fulfillment Summary (August 28, 2018 to August 29, 2018)
-- Expectation: Returns 1 row, customer_state is NULL, the number of undelivered orders is 8, and the sum of on-time and delayed orders is equal to the number of valid deliveries.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @group_by='overall';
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
-- Test 2: Summarize the performance of deliveries by customer state (from 2018-08-28 to 2018-08-29)
-- Expectation: Each state should be listed on a separate line. The total number of valid deliveries, on-time deliveries, delayed deliveries, and undelivered orders for each state should be 50, 49, 1, and 8 respectively.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @group_by='state';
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
-- Test 3: Filter the performance records of SP states (from 2018-08-28 to 2018-08-29)
-- Expectation: Only one row of SP state information should be returned, and the indicators should be consistent with those of the SP row in Test 2.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state='SP';
SET @group_by='state';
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

-- Q11-2 View the details of delayed orders. The ones that have been delayed the longest are listed first.
-- Query the details of delayed orders in the SP state.
-- Expectation: Return 1 delayed order, which is consistent with the "late_order_count" of test 3. The actual delivery time is later than the expected delivery time.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state='SP';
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

-- Q11-3 Query details of undelivered orders
-- Query the details of undelivered orders in the SP state (from 2018-08-28 to 2018-08-29)
-- Expectation: Return 5 orders, which are consistent with the total number of undelivered orders in the SP state, and all the statuses are "canceled".
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state='SP';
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



-- Q09 Seller Performance
-- Test 1: View the national seller list by merchandise sales (from July 1, 2018 to August 31, 2018)
-- Expectation: At most 20 results will be returned. The sales figures are sorted from high to low. The highest seller ranks first, and those with the same sales figures are tied.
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
-- Test 2: View the national seller list by the number of associated orders (from July 1, 2018 to August 31, 2018)
-- Expectation: At most 20 results will be returned. The order count is sorted from high to low. The seller with the highest order count ranks first, and sellers with the same order count are tied.
SET @start_date='2018-07-01';
SET @end_date='2018-08-31';
SET @seller_id=NULL;
SET @seller_state=NULL;
SET @rank_by='orders';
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
-- Test 3: View the list of SP state sellers based on product sales (from 2018-07-01 to 2018-08-31)
-- Expectation: At most 20 items will be returned, all with seller_state as SP, sorted by product sales in descending order, and re-ranked within the SP state.
SET @start_date='2018-07-01';
SET @end_date='2018-08-31';
SET @seller_id=NULL;
SET @seller_state='SP';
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
-- Test 4: Query the sales ranking within the SP state of the specified seller (from 2018-07-01 to 2018-08-31)
-- Expectation: Only return one row for this seller, with a sales amount of 22,975.60, an associated order count of 137, and retain the 3rd place within the state as per Test 3.
SET @start_date='2018-07-01';
SET @end_date='2018-08-31';
SET @seller_id='4869f7a5dfa277a7dca6462dcf3b52b2';
SET @seller_state='SP';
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



-- Q02 Order Status Analysis
-- Test 1: Count the order status in SP state (from 2018-08-28 to 2018-08-29)
-- Expectation: "delivered" is 43 entries (89.58%), "canceled" is 5 entries (10.42%), and the last row "Total" is 48 entries (100.00%).
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state='SP';
WITH status_counts AS (SELECT o.order_status, COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@customer_state IS NULL OR c.customer_state=@customer_state)
    GROUP BY o.order_status)
SELECT order_status, order_count, order_pct
FROM (SELECT order_status, order_count,
        ROUND(100.0 * order_count / SUM(order_count) OVER (), 2) AS order_pct, 0 AS is_total
    FROM status_counts
    UNION ALL
    SELECT 'Total', COALESCE(SUM(order_count), 0),
        CASE WHEN SUM(order_count)>0 THEN 100.00 ELSE NULL END, 1
    FROM status_counts) AS status_report
ORDER BY is_total, order_count DESC, order_status;
-- Test 2: Counting the order statuses across the country (from August 28, 2018 to August 29, 2018)
-- Expectation: "delivered" should be 50 entries (86.21%), "canceled" should be 8 entries (13.79%), and the last row "Total" should be 58 entries (100.00%).
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
WITH status_counts AS (SELECT o.order_status, COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@customer_state IS NULL OR c.customer_state=@customer_state)
    GROUP BY o.order_status)
SELECT order_status, order_count, order_pct
FROM (SELECT order_status, order_count,
        ROUND(100.0 * order_count / SUM(order_count) OVER (), 2) AS order_pct, 0 AS is_total
    FROM status_counts
    UNION ALL
    SELECT 'Total', COALESCE(SUM(order_count), 0),
        CASE WHEN SUM(order_count)>0 THEN 100.00 ELSE NULL END, 1
    FROM status_counts) AS status_report
ORDER BY is_total, order_count DESC, order_status;



-- Q07 Regional Sales Analysis
-- Test 1: View the ranking of all states across the country based on merchandise sales (from 2018-08-28 to 2018-08-29)
-- Expectation: Rank in descending order by merchandise sales. State SP ranks 1st with 4222.65, and the total number of orders and merchandise sales for all states are 50 and 5219.95 respectively.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @order_status=NULL;
SET @rank_by='sales';
WITH order_totals AS (SELECT o.order_id, c.customer_state,
        COALESCE(SUM(oi.price), 0) AS product_sales
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    LEFT JOIN order_items AS oi ON oi.order_id=o.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY o.order_id, c.customer_state),
state_totals AS (SELECT customer_state, COUNT(*) AS order_count,
        SUM(product_sales) AS product_sales,
        ROUND(SUM(product_sales)/COUNT(*), 2) AS avg_product_amount_per_order
    FROM order_totals
    GROUP BY customer_state),
ranked_states AS (SELECT customer_state, order_count, product_sales, avg_product_amount_per_order,
        DENSE_RANK() OVER (ORDER BY CASE
            WHEN @rank_by='orders' THEN order_count
            WHEN @rank_by='average' THEN avg_product_amount_per_order
            ELSE product_sales END DESC) AS state_rank
    FROM state_totals)
SELECT customer_state, order_count, product_sales, avg_product_amount_per_order, state_rank
FROM ranked_states
WHERE (@customer_state IS NULL OR customer_state=@customer_state)
ORDER BY state_rank, customer_state;
-- Test 2: View the ranking of all states across the country based on the number of orders (from 2018-08-28 to 2018-08-29)
-- Expectation: SP, RJ, and PR will rank 1st, 2nd, and 3rd respectively, MG and RS will each have 1 order and tie for 4th place.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @order_status=NULL;
SET @rank_by='orders';
WITH order_totals AS (SELECT o.order_id, c.customer_state,
        COALESCE(SUM(oi.price), 0) AS product_sales
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    LEFT JOIN order_items AS oi ON oi.order_id=o.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY o.order_id, c.customer_state),
state_totals AS (SELECT customer_state, COUNT(*) AS order_count,
        SUM(product_sales) AS product_sales,
        ROUND(SUM(product_sales)/COUNT(*), 2) AS avg_product_amount_per_order
    FROM order_totals
    GROUP BY customer_state),
ranked_states AS (SELECT customer_state, order_count, product_sales, avg_product_amount_per_order,
        DENSE_RANK() OVER (ORDER BY CASE
            WHEN @rank_by='orders' THEN order_count
            WHEN @rank_by='average' THEN avg_product_amount_per_order
            ELSE product_sales END DESC) AS state_rank
    FROM state_totals)
SELECT customer_state, order_count, product_sales, avg_product_amount_per_order, state_rank
FROM ranked_states
WHERE (@customer_state IS NULL OR customer_state=@customer_state)
ORDER BY state_rank, customer_state;
-- Test 3: View the ranking of all states across the country based on the average order amount of goods (from 2018-08-28 to 2018-08-29)
-- Expectation: PR, RS, SP, RJ, MG will rank 1st to 5th respectively. PR will rank 1st with a score of 293.50.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @order_status=NULL;
SET @rank_by='average';
WITH order_totals AS (SELECT o.order_id, c.customer_state,
        COALESCE(SUM(oi.price), 0) AS product_sales
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    LEFT JOIN order_items AS oi ON oi.order_id=o.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY o.order_id, c.customer_state),
state_totals AS (SELECT customer_state, COUNT(*) AS order_count,
        SUM(product_sales) AS product_sales,
        ROUND(SUM(product_sales)/COUNT(*), 2) AS avg_product_amount_per_order
    FROM order_totals
    GROUP BY customer_state),
ranked_states AS (SELECT customer_state, order_count, product_sales, avg_product_amount_per_order,
        DENSE_RANK() OVER (ORDER BY CASE
            WHEN @rank_by='orders' THEN order_count
            WHEN @rank_by='average' THEN avg_product_amount_per_order
            ELSE product_sales END DESC) AS state_rank
    FROM state_totals)
SELECT customer_state, order_count, product_sales, avg_product_amount_per_order, state_rank
FROM ranked_states
WHERE (@customer_state IS NULL OR customer_state=@customer_state)
ORDER BY state_rank, customer_state;
-- Test 4: Query the national average order amount of goods in the SP state
-- Expectation: Only one row will be returned for the SP state, with 43 orders, a total sales amount of 4222.65, an average order amount of goods of 98.20, and the national ranking remains at 3rd.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state='SP';
SET @order_status=NULL;
SET @rank_by='average';
WITH order_totals AS (SELECT o.order_id, c.customer_state,
        COALESCE(SUM(oi.price), 0) AS product_sales
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    LEFT JOIN order_items AS oi ON oi.order_id=o.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY o.order_id, c.customer_state),
state_totals AS (SELECT customer_state, COUNT(*) AS order_count,
        SUM(product_sales) AS product_sales,
        ROUND(SUM(product_sales)/COUNT(*), 2) AS avg_product_amount_per_order
    FROM order_totals
    GROUP BY customer_state),
ranked_states AS (SELECT customer_state, order_count, product_sales, avg_product_amount_per_order,
        DENSE_RANK() OVER (ORDER BY CASE
            WHEN @rank_by='orders' THEN order_count
            WHEN @rank_by='average' THEN avg_product_amount_per_order
            ELSE product_sales END DESC) AS state_rank
    FROM state_totals)
SELECT customer_state, order_count, product_sales, avg_product_amount_per_order, state_rank
FROM ranked_states
WHERE (@customer_state IS NULL OR customer_state=@customer_state)
ORDER BY state_rank, customer_state;
-- Test 5: View the cancellation order ranking by state across the country based on the number of orders (from 2018-08-28 to 2018-08-29)
-- Expectation: SP ranks 1st with 5 orders, CE, DF, and MG each have 1 order tied for 2nd place, the total number of orders is 8, which is consistent with Q02.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @customer_state=NULL;
SET @order_status='canceled';
SET @rank_by='orders';
WITH order_totals AS (SELECT o.order_id, c.customer_state,
        COALESCE(SUM(oi.price), 0) AS product_sales
    FROM orders AS o
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    LEFT JOIN order_items AS oi ON oi.order_id=o.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY o.order_id, c.customer_state),
state_totals AS (SELECT customer_state, COUNT(*) AS order_count,
        SUM(product_sales) AS product_sales,
        ROUND(SUM(product_sales)/COUNT(*), 2) AS avg_product_amount_per_order
    FROM order_totals
    GROUP BY customer_state),
ranked_states AS (SELECT customer_state, order_count, product_sales, avg_product_amount_per_order,
        DENSE_RANK() OVER (ORDER BY CASE
            WHEN @rank_by='orders' THEN order_count
            WHEN @rank_by='average' THEN avg_product_amount_per_order
            ELSE product_sales END DESC) AS state_rank
    FROM state_totals)
SELECT customer_state, order_count, product_sales, avg_product_amount_per_order, state_rank
FROM ranked_states
WHERE (@customer_state IS NULL OR customer_state=@customer_state)
ORDER BY state_rank, customer_state;




-- Q08 Payment Method and Installment Analysis
-- Test 1: Summarize all payment methods and installment tiers (from 2018-08-28 to 2018-08-29)
-- Expectation: Group by payment method and installment frequency, sort payment amounts in descending order, and the sum of the proportion of each group should be approximately 100%.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @payment_type=NULL;
SET @min_installments=NULL;
SET @max_installments=NULL;
WITH payment_totals AS (SELECT p.payment_type, p.payment_installments AS installment_count,
        COUNT(*) AS payment_record_count, COUNT(DISTINCT p.order_id) AS order_count,
        SUM(p.payment_value) AS payment_amount
    FROM payments AS p
    JOIN orders AS o ON o.order_id=p.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@payment_type IS NULL OR p.payment_type=@payment_type)
      AND (@min_installments IS NULL OR p.payment_installments>=@min_installments)
      AND (@max_installments IS NULL OR p.payment_installments<=@max_installments)
    GROUP BY p.payment_type, p.payment_installments)
SELECT payment_type, installment_count, payment_record_count, order_count, payment_amount,
    ROUND(100.0 * payment_amount/NULLIF(SUM(payment_amount) OVER (), 0), 2) AS payment_amount_pct
FROM payment_totals
ORDER BY payment_amount DESC, payment_type, installment_count;
-- Test 2: Filter the payment records for credit card transactions from period 2 to period 4 (from 2018-08-28 to 2018-08-29)
-- Expectation: Only return 3 lines of credit_card's payment records for periods 2, 3, and 4. The amount will be recalculated based on the total payment amount after filtering.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @payment_type='credit_card';
SET @min_installments=2;
SET @max_installments=4;
WITH payment_totals AS (SELECT p.payment_type, p.payment_installments AS installment_count,
        COUNT(*) AS payment_record_count, COUNT(DISTINCT p.order_id) AS order_count,
        SUM(p.payment_value) AS payment_amount
    FROM payments AS p
    JOIN orders AS o ON o.order_id=p.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@payment_type IS NULL OR p.payment_type=@payment_type)
      AND (@min_installments IS NULL OR p.payment_installments>=@min_installments)
      AND (@max_installments IS NULL OR p.payment_installments<=@max_installments)
    GROUP BY p.payment_type, p.payment_installments)
SELECT payment_type, installment_count, payment_record_count, order_count, payment_amount,
    ROUND(100.0 * payment_amount/NULLIF(SUM(payment_amount) OVER (), 0), 2) AS payment_amount_pct
FROM payment_totals
ORDER BY payment_amount DESC, payment_type, installment_count;
-- Test 3: Filtering undefined payment methods (from 2018-08-28 to 2018-08-29)
-- Expectation: Returns 1 row, with 1 installment, payment record count and order count both being 2, payment amount being 0.00, and amount percentage being NULL.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @payment_type='not_defined';
SET @min_installments=NULL;
SET @max_installments=NULL;
WITH payment_totals AS (SELECT p.payment_type, p.payment_installments AS installment_count,
        COUNT(*) AS payment_record_count, COUNT(DISTINCT p.order_id) AS order_count,
        SUM(p.payment_value) AS payment_amount
    FROM payments AS p
    JOIN orders AS o ON o.order_id=p.order_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@payment_type IS NULL OR p.payment_type=@payment_type)
      AND (@min_installments IS NULL OR p.payment_installments>=@min_installments)
      AND (@max_installments IS NULL OR p.payment_installments<=@max_installments)
    GROUP BY p.payment_type, p.payment_installments)
SELECT payment_type, installment_count, payment_record_count, order_count, payment_amount,
    ROUND(100.0 * payment_amount/NULLIF(SUM(payment_amount) OVER (), 0), 2) AS payment_amount_pct
FROM payment_totals
ORDER BY payment_amount DESC, payment_type, installment_count;



-- Q10 Customer Satisfaction and Low Rating Orders
-- Q10-1 Evaluation Summary
-- Test 1: Summarize all valid evaluations (from 2018-08-28 to 2018-08-29)
-- Expectation: Return 1-5 stars and the last row Total, a total of 6 rows. The total number of valid evaluations is 842, with an average rating of 4.34.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @min_score=NULL;
SET @max_score=NULL;
SET @order_status=NULL;
SET @customer_state=NULL;
WITH filtered_reviews AS (SELECT r.review_score
    FROM reviews AS r
    JOIN orders AS o ON o.order_id=r.order_id
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    WHERE r.review_creation_date>=@start_date
      AND r.review_creation_date<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND r.review_score BETWEEN 1 AND 5
      AND (@min_score IS NULL OR r.review_score>=@min_score)
      AND (@max_score IS NULL OR r.review_score<=@max_score)
      AND (@order_status IS NULL OR o.order_status=@order_status)
      AND (@customer_state IS NULL OR c.customer_state=@customer_state)),
stars AS (SELECT 1 AS review_score UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5),
score_counts AS (SELECT review_score, COUNT(*) AS score_count
    FROM filtered_reviews GROUP BY review_score),
review_summary AS (SELECT COUNT(*) AS valid_review_count, ROUND(AVG(review_score), 2) AS avg_score
    FROM filtered_reviews)
SELECT review_score, score_count, score_pct, avg_score
FROM (SELECT CAST(s.review_score AS CHAR) AS review_score,
        COALESCE(sc.score_count, 0) AS score_count,
        ROUND(100.0 * COALESCE(sc.score_count, 0)/NULLIF(rs.valid_review_count, 0), 2) AS score_pct,
        NULL AS avg_score, s.review_score AS sort_order
    FROM stars AS s
    LEFT JOIN score_counts AS sc ON sc.review_score=s.review_score
    CROSS JOIN review_summary AS rs
    UNION ALL
    SELECT 'Total', valid_review_count,
        CASE WHEN valid_review_count>0 THEN 100.00 END, avg_score, 6
    FROM review_summary) AS review_report
ORDER BY sort_order;
-- Test 2: Summarize the low-rated reviews of delivered orders in SP state (from 2018-08-28 to 2018-08-29)
-- Expectation: 1 star - 25 reviews, 2 stars - 7 reviews, 3-5 stars - 0 each, Total 32 reviews, average rating 1.22.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @min_score=1;
SET @max_score=2;
SET @order_status='delivered';
SET @customer_state='SP';
WITH filtered_reviews AS (SELECT r.review_score
    FROM reviews AS r
    JOIN orders AS o ON o.order_id=r.order_id
    LEFT JOIN customers AS c ON c.customer_id=o.customer_id
    WHERE r.review_creation_date>=@start_date
      AND r.review_creation_date<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND r.review_score BETWEEN 1 AND 5
      AND (@min_score IS NULL OR r.review_score>=@min_score)
      AND (@max_score IS NULL OR r.review_score<=@max_score)
      AND (@order_status IS NULL OR o.order_status=@order_status)
      AND (@customer_state IS NULL OR c.customer_state=@customer_state)),
stars AS (SELECT 1 AS review_score UNION ALL SELECT 2 UNION ALL SELECT 3
    UNION ALL SELECT 4 UNION ALL SELECT 5),
score_counts AS (SELECT review_score, COUNT(*) AS score_count
    FROM filtered_reviews GROUP BY review_score),
review_summary AS (SELECT COUNT(*) AS valid_review_count, ROUND(AVG(review_score), 2) AS avg_score
    FROM filtered_reviews)
SELECT review_score, score_count, score_pct, avg_score
FROM (SELECT CAST(s.review_score AS CHAR) AS review_score,
        COALESCE(sc.score_count, 0) AS score_count,
        ROUND(100.0 * COALESCE(sc.score_count, 0)/NULLIF(rs.valid_review_count, 0), 2) AS score_pct,
        NULL AS avg_score, s.review_score AS sort_order
    FROM stars AS s
    LEFT JOIN score_counts AS sc ON sc.review_score=s.review_score
    CROSS JOIN review_summary AS rs
    UNION ALL
    SELECT 'Total', valid_review_count,
        CASE WHEN valid_review_count>0 THEN 100.00 END, avg_score, 6
    FROM review_summary) AS review_report
ORDER BY sort_order;
-- Q10-2 Low Rating Order Details: Limited to 1-2 stars, one review per line
-- Test 1: Query low rating reviews for delivered orders in SP state (from 2018-08-28 to 2018-08-29)
-- Expectation: Return 32 review details, including 25 1-star reviews and 7 2-star reviews, consistent with Test 2 of Q10-1.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @min_score=1;
SET @max_score=2;
SET @order_status='delivered';
SET @customer_state='SP';
SELECT r.order_id, r.review_score, r.review_creation_date,
    r.review_comment_title, r.review_comment_message, o.order_status,
    o.order_estimated_delivery_date, o.order_delivered_customer_date
FROM reviews AS r
JOIN orders AS o ON o.order_id=r.order_id
LEFT JOIN customers AS c ON c.customer_id=o.customer_id
WHERE r.review_creation_date>=@start_date
  AND r.review_creation_date<DATE_ADD(@end_date, INTERVAL 1 DAY)
  AND r.review_score BETWEEN 1 AND 2
  AND (@min_score IS NULL OR r.review_score>=@min_score)
  AND (@max_score IS NULL OR r.review_score<=@max_score)
  AND (@order_status IS NULL OR o.order_status=@order_status)
  AND (@customer_state IS NULL OR c.customer_state=@customer_state)
ORDER BY r.review_score, r.review_creation_date DESC, r.order_id, r.review_id;



-- Q12 Best-selling Products and Category Ranking
-- Test 1: View the top 3 best-selling products based on the number of sales (August 28, 2018 to August 29, 2018)
-- Expectation: Rank in descending order by sales volume. The 1st, 2nd, and 3rd place products should have sold 5, 3, and 2 units respectively, and all the tied 3rd place products should be retained.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @rank_target='product';
SET @category=NULL;
SET @rank_by='units';
SET @top_n=3;
SET @order_status=NULL;
WITH sales_totals AS (SELECT
        CASE WHEN @rank_target='product' THEN oi.product_id END AS product_id,
        p.product_category_name AS category_original,
        COUNT(*) AS units_sold, COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.price) AS product_sales
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id=o.order_id
    LEFT JOIN products AS p ON p.product_id=oi.product_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@category IS NULL OR p.product_category_name=@category)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY CASE WHEN @rank_target='product' THEN oi.product_id END, p.product_category_name),
ranked_sales AS (SELECT product_id, category_original, units_sold, order_count, product_sales,
        DENSE_RANK() OVER (ORDER BY CASE WHEN @rank_by='sales' THEN product_sales
            ELSE units_sold END DESC) AS sales_rank
    FROM sales_totals)
SELECT r.product_id,
    COALESCE(NULLIF(pc.product_category_name_english, ''), r.category_original, 'Unknown') AS category_display,
    r.units_sold, r.order_count, r.product_sales, r.sales_rank
FROM ranked_sales AS r
LEFT JOIN product_categories AS pc ON pc.product_category_name=r.category_original
WHERE (@top_n IS NULL OR r.sales_rank<=@top_n)
ORDER BY r.sales_rank, r.category_original, r.product_id;
-- Test 2: View the top 3 categories based on sales volume of products (from 2018-08-28 to 2018-08-29)
-- Expectation: The categories are ranked in descending order by sales volume, with product_id set to NULL, and only the top 3 rankings are retained.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @rank_target='category';
SET @category=NULL;
SET @rank_by='sales';
SET @top_n=3;
SET @order_status=NULL;
WITH sales_totals AS (SELECT
        CASE WHEN @rank_target='product' THEN oi.product_id END AS product_id,
        p.product_category_name AS category_original,
        COUNT(*) AS units_sold, COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.price) AS product_sales
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id=o.order_id
    LEFT JOIN products AS p ON p.product_id=oi.product_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@category IS NULL OR p.product_category_name=@category)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY CASE WHEN @rank_target='product' THEN oi.product_id END, p.product_category_name),
ranked_sales AS (SELECT product_id, category_original, units_sold, order_count, product_sales,
        DENSE_RANK() OVER (ORDER BY CASE WHEN @rank_by='sales' THEN product_sales
            ELSE units_sold END DESC) AS sales_rank
    FROM sales_totals)
SELECT r.product_id,
    COALESCE(NULLIF(pc.product_category_name_english, ''), r.category_original, 'Unknown') AS category_display,
    r.units_sold, r.order_count, r.product_sales, r.sales_rank
FROM ranked_sales AS r
LEFT JOIN product_categories AS pc ON pc.product_category_name=r.category_original
WHERE (@top_n IS NULL OR r.sales_rank<=@top_n)
ORDER BY r.sales_rank, r.category_original, r.product_id;
-- Test 3: View the ranking of products within the computer accessories category based on sales volume (from 2018-08-28 to 2018-08-29)
-- Expectation: The "category_display" column for all rows should be "computers_accessories", the "product_id" should have a value, ranked in descending order by sales volume, and the first item should be numbered 1.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @rank_target='product';
SET @category='informatica_acessorios';
SET @rank_by='sales';
SET @top_n=NULL;
SET @order_status=NULL;
WITH sales_totals AS (SELECT
        CASE WHEN @rank_target='product' THEN oi.product_id END AS product_id,
        p.product_category_name AS category_original,
        COUNT(*) AS units_sold, COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.price) AS product_sales
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id=o.order_id
    LEFT JOIN products AS p ON p.product_id=oi.product_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@category IS NULL OR p.product_category_name=@category)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY CASE WHEN @rank_target='product' THEN oi.product_id END, p.product_category_name),
ranked_sales AS (SELECT product_id, category_original, units_sold, order_count, product_sales,
        DENSE_RANK() OVER (ORDER BY CASE WHEN @rank_by='sales' THEN product_sales
            ELSE units_sold END DESC) AS sales_rank
    FROM sales_totals)
SELECT r.product_id,
    COALESCE(NULLIF(pc.product_category_name_english, ''), r.category_original, 'Unknown') AS category_display,
    r.units_sold, r.order_count, r.product_sales, r.sales_rank
FROM ranked_sales AS r
LEFT JOIN product_categories AS pc ON pc.product_category_name=r.category_original
WHERE (@top_n IS NULL OR r.sales_rank<=@top_n)
ORDER BY r.sales_rank, r.category_original, r.product_id;
-- Test 4: Ranking of goods for cancelled orders (from 2018-08-28 to 2018-08-29)
-- Expectation: The query should execute normally and return 0 rows. Test Q06 Test 6 has confirmed that the number of cancelled order details in the same period is 0.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @rank_target='product';
SET @category=NULL;
SET @rank_by='sales';
SET @top_n=NULL;
SET @order_status='canceled';
WITH sales_totals AS (SELECT
        CASE WHEN @rank_target='product' THEN oi.product_id END AS product_id,
        p.product_category_name AS category_original,
        COUNT(*) AS units_sold, COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.price) AS product_sales
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id=o.order_id
    LEFT JOIN products AS p ON p.product_id=oi.product_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@category IS NULL OR p.product_category_name=@category)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY CASE WHEN @rank_target='product' THEN oi.product_id END, p.product_category_name),
ranked_sales AS (SELECT product_id, category_original, units_sold, order_count, product_sales,
        DENSE_RANK() OVER (ORDER BY CASE WHEN @rank_by='sales' THEN product_sales
            ELSE units_sold END DESC) AS sales_rank
    FROM sales_totals)
SELECT r.product_id,
    COALESCE(NULLIF(pc.product_category_name_english, ''), r.category_original, 'Unknown') AS category_display,
    r.units_sold, r.order_count, r.product_sales, r.sales_rank
FROM ranked_sales AS r
LEFT JOIN product_categories AS pc ON pc.product_category_name=r.category_original
WHERE (@top_n IS NULL OR r.sales_rank<=@top_n)
ORDER BY r.sales_rank, r.category_original, r.product_id;
-- Test 5: Ranking of the number of cancelled order items within the entire date range (from 2016-09-05 to 2018-10-17)
-- Expectation: Cancelled order items with detailed product information are summarized by product, ranked in descending order by quantity. If the quantities are the same, the products are listed together and all rankings are displayed.
SET @start_date='2016-09-05';
SET @end_date='2018-10-17';
SET @rank_target='product';
SET @category=NULL;
SET @rank_by='units';
SET @top_n=NULL;
SET @order_status='canceled';
WITH sales_totals AS (SELECT
        CASE WHEN @rank_target='product' THEN oi.product_id END AS product_id,
        p.product_category_name AS category_original,
        COUNT(*) AS units_sold, COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.price) AS product_sales
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id=o.order_id
    LEFT JOIN products AS p ON p.product_id=oi.product_id
    WHERE o.order_purchase_timestamp>=@start_date
      AND o.order_purchase_timestamp<DATE_ADD(@end_date, INTERVAL 1 DAY)
      AND (@category IS NULL OR p.product_category_name=@category)
      AND ((@order_status IS NULL AND o.order_status<>'canceled') OR o.order_status=@order_status)
    GROUP BY CASE WHEN @rank_target='product' THEN oi.product_id END, p.product_category_name),
ranked_sales AS (SELECT product_id, category_original, units_sold, order_count, product_sales,
        DENSE_RANK() OVER (ORDER BY CASE WHEN @rank_by='sales' THEN product_sales
            ELSE units_sold END DESC) AS sales_rank
    FROM sales_totals)
SELECT r.product_id,
    COALESCE(NULLIF(pc.product_category_name_english, ''), r.category_original, 'Unknown') AS category_display,
    r.units_sold, r.order_count, r.product_sales, r.sales_rank
FROM ranked_sales AS r
LEFT JOIN product_categories AS pc ON pc.product_category_name=r.category_original
WHERE (@top_n IS NULL OR r.sales_rank<=@top_n)
ORDER BY r.sales_rank, r.category_original, r.product_id;