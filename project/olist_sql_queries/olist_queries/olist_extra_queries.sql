-- Olist Extended Query
USE olist_db;

-- Q02 Order Status Analysis
-- Based on the order date, including the start and end dates
-- The customer's state can be specified. When "customer_state" is set to NULL, it will cover the entire country
-- Each row shows the number and percentage of orders for a specific order status. The last row, "Total", summarizes all the orders within the selected range, including cancelled orders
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

-- Q07 Regional Sales Analysis
-- Based on the order date and the state of the customer, including the start and end dates
-- Each row displays the number of orders for a state, the total sales of goods, the average order amount of goods, and the ranking
-- When the customer's state is set to NULL, it shows the national list. When a specific state is specified, only that state and its national ranking are displayed
-- The ranking indicators can be selected as 'orders' (number of orders), 'sales' (total sales of goods), or 'average' (average order amount of goods)
-- The sales of goods do not include shipping fees
-- When the order status is set to NULL, cancelled orders are excluded by default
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

-- Q08 Payment Method and Installment Analysis
-- Filter by the order placement date of the associated orders, including the start and end dates
-- Payment methods and installment upper/lower limits are selectable. When set to NULL, the corresponding conditions will be skipped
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



-- Q10 Customer Satisfaction and Low Rating Orders
-- Filter by evaluation creation date. Both the start and end dates must be filled in, and the start and end dates should be included.
-- Skip the corresponding conditions when the rating range, order status, and customer state are set to NULL.
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @min_score=NULL;
SET @max_score=NULL;
SET @order_status=NULL;
SET @customer_state=NULL;
-- 1. Evaluation Summary: One star rating per row, with the proportion calculated as the denominator being the total number of valid evaluations after filtering
-- The percentages for each star rating are rounded to two decimal places, and the sum of the values may slightly exceed or fall short of 100%
-- The interface table displays the first three columns. The avg_score of the Total row is displayed separately below the table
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

-- 2. Details of low-rated orders: Limited to 1-2 stars, with one review per line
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



-- Q12 Best-selling Products and Categories Ranking
-- Filter by order date, including start and end dates. When category is set to NULL, count all categories
-- Ranking objects can be 'product' or 'category', ranking indicators can be 'units' or 'sales'
-- Top N can be filtered by ranking and retain ties. Set to NULL to display all
-- Order status set to NULL defaults to excluding canceled, consistent with Q06口径
SET @start_date='2018-08-28';
SET @end_date='2018-08-29';
SET @rank_target='product';
SET @category=NULL;
SET @rank_by='units';
SET @top_n=10;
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