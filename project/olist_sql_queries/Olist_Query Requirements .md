# Olist Platform Operation Management System

## Business Query Requirements

## 1. Core Functions and Query Requirements

The following table summarizes the core management functions that are recommended to be prioritized for implementation and the three types of business analysis. Specific filtering conditions, data tables, and result fields can be found in Q01–Q12 below. 

| Function Category | Topic | Function Description and Key Metrics | Corresponding Requirements |
|---|---|---|---|
| Core Management | Order Inquiry and Details | Filter orders by order ID, customer, date, and status; view details of products, sellers, payments, and deliveries. After verifying any anomalies, the operation staff can correct the order status. | Q01 |
| Core Management | Customer Information Query | Search for customers by customer ID, unique customer ID, or location, and view the number of their associated orders. | Q03 |
| Core Management | Seller Information Query | Search for seller information by seller ID or location. | Q04 |
| Core Management | Product Information Query | Search for product and category information by using product ID, category, or product attributes. | Q05 |
| Core Analysis | Sales Summary | Select a date range to view the sales amount and order quantity of the products. It can be summarized by day, week, or month. By default, cancelled orders are excluded; the sales amount of the products uses `order_items.price`, excluding shipping fees. | Q06 |
| Core Analysis | Performance of Fulfillment | Compare the actual and expected delivery times of the delivered orders, and calculate the delay ratio. Un-delivered orders are displayed separately and are not included in the delay ratio of the delivered orders. | Q11 |
| Core Analysis | Seller Performance | Calculate the total amount of product details and the number of associated orders by the sellers. When the same order involves multiple sellers, the order counts are separately recorded for each relevant seller; the sales amount only includes the product details of each individual seller. | Q09 |


The above represents the primary scope for implementation as suggested. Q02, Q07, Q08, Q10 and Q12 are considered as additional requirements and can be scheduled according to the development timeline.

## 2. Complete Business Query List

### A. Order Management

#### Q01 Order Query, Details, and Exception Status Correction (Core)

- **Business Requirements:** Operations personnel can directly search for a specific order by order ID, or filter by customer, order date, and order status. They can also browse in pages. After finding an order, they can view the order items, seller, payment, delivery, and review information. If the status in the database is incorrect, the operations personnel can correct it in the database copy.
- **Filter Conditions:** Order ID, Customer ID, Order Date Range, Order Status; Sorting and Pagination (optional).
- **Data Tables:** `orders`, `customers`, `order_items`, `products`, `sellers`, `payments`, `reviews`.
- **Query Results:** The order list shows the order ID, customer, order date, status, and estimated delivery date; the details show product/seller details, product amount, shipping fee, payment records, delivery date, and reviews.
- **Key Metrics:** One row per order in the list; the total amount of goods is summarized by `order_items.price`, and shipping fee is listed separately. Details such as goods, payment, and reviews need to be read separately or pre-summarized to avoid repeated accumulation after connection. Exception status correction is only for demonstrating exception handling and does not represent the modification of Olist's actual orders or the original CSV; after correction, the updated results are displayed.

#### Q02 Order Status Analysis (Extension)

- **Business Requirements:** View the number and proportion of orders in each status during a specified period to understand the order processing situation.
- **Filter Conditions:** Order Date Range, Customer State (optional).
- **Data Tables:** `orders`; when filtering by state, use `customers`.
- **Query Results:** Number and proportion of orders in each status, and the total number of orders within the selected range.
- **Key Metrics:** Date is based on `order_purchase_timestamp`; orders are deduplicated by `order_id`; the denominator for the proportion includes all orders within the selected range, including `canceled`.

### B. Basic Information Query

#### Q03 Customer Information Query (Core)

- **Business Requirement:** Search for customer information by customer identifier or region, and view the associated orders.
- **Filter Conditions:** `customer_id`, `customer_unique_id`, state, city (optional).
- **Data Tables:** `customers`, `orders`.
- **Query Results:** Customer record ID, unique customer ID, postal code prefix, city, state, and number of associated orders.
- **Key Metrics:** `customer_id` is the customer record ID used in the orders; `customer_unique_id` is used to identify the same customer across orders; the number of orders is deduplicated by `order_id`.

#### Q04 Seller Information Query (Core)

- **Business Requirement:** Search for seller information by seller ID or region, and also view the distribution of sellers by state or city.
- **Filter Conditions:** Seller ID, state, city, regional statistics level (optional).
- **Data Table:** `sellers`.
- **Query Results:** Seller ID, postal code prefix, city, state; the regional distribution shows regions, number of sellers, and ranking.
- **Key Metrics:** Seller count is deduplicated by `seller_id`; city display also shows state. 

#### Q05 Product Information Query (Core)

- **Business Requirement:** Search for product catalog information by product ID, category, or product attributes.
- **Filter Conditions:** Product ID, category, weight and length/width/height range (optional).
- **Data Tables:** `products`, `product_categories`.
- **Query Results:** Product ID, original/English category, name and description length, number of images, weight and size.
- **Key Metrics:** Seller count is deduplicated by `seller_id`; city display also shows state. Data set does not include current inventory, thus no inventory query is provided.

### C. Sales and Payment Analysis

#### Q06 Platform Sales Summary and Trends (Core)

- **Business Requirement:** Operations personnel can select a date range, such as a single day, consecutive days, or an entire month, to query the sales summary. They can also view changes by day, week, or month.
- **Filter Conditions:** Start date, end date, statistical granularity (summary/day/week/month), customer state, and order status (optional).
- **Data Tables:** `orders`, `order_items`; when filtering by customer state, use `customers`.
- **Query Results:** Number of orders, number of sold items, total product sales, total shipping cost, average order amount per product; trend results show the number of orders and sales for each period.
- **Key Metrics:** Date is based on `order_purchase_timestamp`, both start and end dates are included. Default excludes `canceled`; when specifying a status, statistics are based on the selected status. Product sales are the sum of `order_items.price`, excluding shipping cost; average order amount = product sales ÷ deduplicated order count.

#### Q07 Regional Sales Analysis (Extended)


- **Business Requirements:** Compare the order volume and sales performance for the specified period by Brazilian state.
- **Filter Conditions:** Start and end dates, customer state (optional), sorting criteria (order quantity/sales amount/average order amount).
- **Data Tables:** `orders`, `customers`, `order_items`.
- **Query Results:** State code, order quantity, total sales amount, average order amount, and ranking.
- **Key Metrics:** Region is based on the `customer_state` of the customers; first, summarize sales amount by orders, then by state; the range of order status is consistent with Q06.

#### Q08 Payment Methods and Installment Analysis (Extended) 

- **Business Requirements:** Examine the usage of different payment methods and installment frequencies, as well as the payment amount structure.
- **Filter Conditions:** Order date, payment method, range of installment frequencies (optional).
- **Data Tables:** `orders`, `payments`.
- **Query Results:** Payment method, installment level, number of payment records, number of involved orders, payment amount, and proportion.
- **Key Metrics:** Date is filtered based on the order date of the associated orders; amount uses `payment_value`; the number of payment records is counted by payment detail rows, and the number of orders is deduplicated by `order_id`.

### D. Seller and Review Analysis

#### Q09 Seller Performance Analysis (Core)

- **Business Requirement:** Compare the sales amounts and associated order counts of different sellers to understand their sales performance.
- **Filter Conditions:** Order date range, seller ID, seller state (optional); Sorting indicators (sales amount/associated order count).
- **Data Tables:** `sellers`, `orders`, `order_items`.
- **Query Results:** Seller ID, state, sales amount, associated order count, and ranking.
- **Key Metrics:** Sales amount is the total of `order_items.price` in the order details of the seller, excluding shipping costs; Order count is calculated by removing duplicates based on different `order_id` of the seller. If an order involves multiple sellers, it is counted separately for each seller; Amount is only included in the seller's own product details.

#### Q10 Customer Satisfaction and Low Rating Orders (Extension)

- **Business Requirement:** View the overall order evaluation situation during a specified period and identify low-rated orders.
- **Filter Conditions:** Evaluation date, rating range, order status, customer state (optional); Statistical or detailed mode.
- **Data Tables:** `reviews`, `orders`; When filtering by state, use `customers`.
- **Query Results:** Summarized display of the number of valid evaluations, average rating, and the number and proportion of each star rating; Detailed low-rated order display shows order ID, rating, evaluation content, and delivery information.
- **Key Metrics:** Date is based on `review_creation_date`; Low ratings are defined as 1–2 stars. The evaluation is at the order level and does not represent the seller or product ratings.

### E. Fulfillment and Product Sales Analysis

#### Q11 Fulfillment Performance Analysis (Core)

- **Business Requirement:** Compare the actual and estimated delivery times of delivered orders, and examine on-time delivery, delayed delivery, and overall fulfillment performance.
- **Filter Conditions:** Order date range, customer state (optional), statistical dimension (overall/by state).
- **Data Tables:** `orders`; When filtering by state, use `customers`.
- **Query Results:** Valid delivered order count, on-time order count, delayed order count, delay ratio, average fulfillment days; Delayed orders display order ID, estimated/actual delivery date, and delay days.
- **Key Metrics:** Only consider delivered orders with valid estimated and actual delivery times as delays; Orders that are not delivered are shown separately and are not included in the delay ratio. Fulfillment duration = actual delivery time − order time.

#### Q12 Best-Selling Products and Category Rankings (Extension)

- **Business Requirement:** Find products or categories with better performance during a specified period based on sales volume or product sales amount.
- **Filter Conditions:** Order date range, ranking object (product/category), product category, ranking indicator (quantity/sales amount), Top N (optional).
- **Data Tables:** `orders`, `order_items`, `products`, `product_categories`.
- **Query Results:** Product or category, number of sold items, number of orders, sales amount of the product, and ranking; the product ranking also displays the product ID.
- **Key Metrics:** Sales amount is the sum of `order_items.price`, excluding shipping fees; the number of orders is determined by `order_id` without duplication; the range of order status is consistent with Q06.
  
## Unified Data口径

- Sales amount uses `order_items.price`, excluding shipping fees; shipping fees use `freight_value`， and payment amount uses `payments.payment_value`.
- When counting the number of orders， duplicate orders are identified by `order_id`； the same customer across orders is identified using `customer_unique_id`.
- The dataset does not include current inventory， platform commissions or profits， and historical records should not be described as real-time data.
