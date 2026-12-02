# Olist SQL Test Record
- Test Environment: Local MariaDB, executed using phpMyAdmin, database is `olist_db`
- Test Script: `test_queries.sql`. When rerunning, execute the corresponding SQL based on the query number and test case number as instructed below.
- Execution Notes: The first run encountered a sorting rule conflict (`#1267`). After executing `USE olist_db;`, add `SET NAMES utf8mb4 COLLATE utf8mb4_general_ci;` and re-run to successfully complete.
## Core Query
### Q01 Order Query and Details
#### Q01-1 Filter by Order ID
- Test Input: Order ID is `35a972d7f8436f405b56e36add1a7140`, all other filtering conditions are `NULL`
- Expected Result: Returns 1 row, and `order_id` is the same as the input
- Actual Result: Returns 1 row, `order_id` is the same as the input, and the order status is `delivered`
- Test Conclusion: Passed

#### Q01-2 Order Details
- Test Input: Use the order ID `35a972d7f8436f405b56e36add1a7140` returned from Q01-1
- Expected Result: Retrieve the goods, seller, total amount, payment, delivery, and evaluation of this order. The total amount of goods and shipping fee should be consistent with the detailed totals, and the delivery status and estimated delivery time should be the same as Q01-1.
- Test Conclusion: Passed
| Checked Item | Actual Result |
| --- | --- |
| Product and Seller Details | Returned 1 product detail, including product and seller IDs. The product amount is 84.99 and the shipping fee is 8.76. |
| Total Amount Summary | The total amount for the goods is 84.99, and the shipping fee is 8.76, which is consistent with the details. |
| Payment Record | Returned 1 credit card payment record. It is divided into 1 installment. The payment amount is 93.75, which is equal to the sum of the product price and the shipping fee. |
| Delivery Information | The status is `delivered`, and the estimated delivery time is `2018-09-05 00:00:00`, which is the same as Q01-1. The actual delivery time was `2018-08-30 16:23:36`. |
| Evaluation Record | Returned 1 5-star evaluation, with both the evaluation title and content being `NULL`. |

#### Q01-3 Order Status Correction Demonstration
- Test Input: Order ID `10a045cdf6a5650c21e9cfeb60384c16`, Target Status: `processing`
- Expected Result: The order status in the temporary table is changed from `canceled` to `processing`, while the status in the original `orders` table remains `canceled`
- Actual Result: Before correction in the temporary table, the status was `canceled`, and after correction, it became `processing`. The query result in the original table is still `canceled`
- Test Conclusion: The status correction is consistent with the original table verification.


### Q03 Customer Information Query
#### Q03-1 Browse Customer List by Region
##### Test 1: Select State Only
- Test Input: State is `SP`, City is `NULL`.
- Expected Result: The first page returns at most 20 items, all belonging to the `SP` state.
- Actual Result: 20 items are returned, all from the `adamantina` region, with customer IDs sorted in ascending order.
- Test Conclusion: Pass.
##### Test 2: Select State First, Then City
- Test Input: State is `SP`, City is `sao paulo`.
- Expected Result: The first page returns at most 20 items, with both the state and city matching the input.
- Actual Result: 20 items are returned, all belonging to the `SP` state's `sao paulo` city, with customer IDs sorted in ascending order.
- Test Conclusion: Pass.
##### Test 3: Select City Only, State Left Blank
- Test Input: State is `NULL`, City is `sao paulo`.
- Expected Result: The state is a required field, and the query returns 0 results.
- Actual Result: 0 results are returned.
- Test Conclusion: As expected.
#### Q03-2 Query Customer Information and Associated Order Count by Customer ID
##### Test 1: Query an Existing Customer ID
- Test Input: `customer_id = 898b7fee99c4e42170ab69ba59be0a8b`.
- Expected Result: Returns 1 customer record, with the customer ID matching the input, and at least 1 associated order.
- Actual Result: 1 matching record is returned, located in the `SP` state's `limeira` city, with `order_count = 1`.
- Test Conclusion: Pass.
##### Test 2: Query an Non-Existing Customer ID
- Test Input: `customer_id = 00000000000000000000000000000000`.
- Expected Result: The query executes normally and returns 0 customer records.
- Actual Result: phpMyAdmin shows the query result as empty (0 rows).
- Test Conclusion: Pass.
#### Q03-3 Query Associated Orders by Customer Unique ID
##### Test 1: Query an Existing Customer Unique ID
- Test Input: `customer_unique_id = 24ac2b4327e25baf39f2119e4228976a`.
- Expected Result: Returns 1 order, with the order ID consistent with Q01-1, and the order status is `delivered`.
- Actual Result: 1 order is returned, with the order ID `35a972d7f8436f405b56e36add1a7140`, status `delivered`.
- Test Conclusion: Pass.
##### Test 2: Query an Non-Existing Customer Unique ID
- Test Input: `customer_unique_id = 00000000000000000000000000000000`.
- Expected Result: The query executes normally and returns 0 orders.
- Actual result: phpMyAdmin shows that the query result is empty (0 rows).
- Test conclusion: Pass.


### Q04 Seller Information Query
#### Q04-1 Query Seller Information and Associated Order Count by Seller ID
##### Test 1: Query Existing Seller ID
- Test Input: `seller_id = 9f505651f4a6abe901a56cdc21508025`, taken from Q01-2的商品 details.
- Expected Result： Returns 1 seller record， the seller ID matches the input， and the associated order count is at least 1.
- Actual Result： Returns 1 matching record. The seller is located in the `SP` state in the `sao paulo` city， with the postal code prefix of `04102`， and the associated order count is 397.
- Test Conclusion： Passed.
##### Test 2： Query Non-existent Seller ID
- Test Input： `seller_id = 00000000000000000000000000000000`.
- Expected Result： The query executes normally and returns 0 seller records.
- Actual Result： The query executes normally and returns 0 rows.
- Test Conclusion： Passed.
#### Q04-2 Browse Seller List by Region
##### Test 1： Select State Only
- Test Input： State as `SP`， City as `NULL`.
- Expected Result： The first page returns a maximum of 20 records， all states are `SP`. Sorted by city in ascending order， and within the same city， sellers are sorted by seller ID in ascending order.
- Actual Result： Returns 20 records， all states are `SP`. City sorted in ascending order， sellers' IDs within the same city sorted in ascending order.
- Test Conclusion： Passed.
##### Test 2： Select State First， Then City
- Test Input： State as `SP`， City as `sao paulo`.
- Expected Result： The first page returns a maximum of 20 records， each record's state and city are consistent with the input， and seller IDs are sorted in ascending order.
- Actual Result： Returns 20 records， all belong to the `SP` state in the `sao paulo` city， and seller IDs are sorted in ascending order.
- Test Conclusion： Passed.
#### Q04-3 Count and Rank Sellers by State or City
| Test Case | Test Input | Expected Result | Actual Result | Conclusion |
| --- | --- | --- | --- | --- |
| Test 1: Ranking by State | `distribution_level = 'state'`, state is `NULL` | Each state is listed on a separate line, with `seller_city` being `NULL`, ranked in descending order by the number of sellers. | `SP` has 1,849 sellers, ranking 1st. `MS` and `RN` each have 5 sellers, tied for 14th place, and the next one, `MT`, ranks 15th. | Passed |
| Test 2: National City Ranking | `distribution_level = 'city'`, state is `NULL` | Summarized by combining states and cities, multiple cities in the same state are ranked together. | `Sao Paulo` has 694 sellers, ranking 1st. `Osasco`, `Sao Bernardo do Campo`, and `Sorocaba` each have 32 sellers, tied for 12th place, and the next one, `Brasilia`, ranks 13th. | Passed |
| Test 3: City Ranking within SP State | `distribution_level = 'city'`, state is `SP` | Only shows cities within the SP state and re-ranks them within the state. | The states in the query results are all `SP`. `Sao Paulo` has 694 sellers and ranks 1st, `Ribeirao Preto` has 52 sellers and moves from 5th nationwide to 2nd within the state. | Passed |


### Q05 Product Information Query
#### Test 1: Query by Product ID
- Test Input: `product_id = d04857e7b4b708ee8b8b9921163edba3`, all other filtering conditions are `NULL`.
- Expected Result: Return 1 product record, with the product ID matching the input exactly.
- Actual Result: Return 1 matching record. The original category is `informatica_acessorios`, and the English display category is `computers_accessories`. The weight is 450 grams, and the length, width, and height are 16, 20, and 4 centimeters respectively.
- Test Conclusion: Passed.
#### Test 2: Filter by Product ID, Category, and Weight
- Test Input: Use the same product ID as Test 1, set the category to `informatica_acessorios`, and set the weight range to 450 grams for both upper and lower limits, with size conditions all set to `NULL`.
- Expected Result: Return the same product record, verifying that the product weight still meets the filtering conditions when it equals the upper and lower limits.
- Actual Result: Return 1 matching record. The product ID is the same as Test 1, the original category is `informatica_acessorios`, and the weight is 450 grams.
- Test Conclusion: Passed.
#### Test 3: Filter by Product Weight Range
- Test Input: Weight lower limit of 400 grams, upper limit of 500 grams, all other filtering conditions are `NULL`.
- Expected Result: The first page returns a maximum of 20 products. All products have a weight between 400–500 grams, including the upper and lower limits.
- Actual Result: The first page returns 20 products, covering multiple product categories. The weights are within the specified range, and both 400 grams and 500 grams are present in the results.
- Test Conclusion: Passed.
#### Test 4: Filter by Product Length Range
- Test Input: Length lower limit of 16 centimeters, upper limit of 20 centimeters, all other filtering conditions are `NULL`.
- Expected Result: The first page returns a maximum of 20 products. All products have a length between 16–20 centimeters, including the upper and lower limits.
- Actual Result: The first page returns 20 products, with lengths within the specified range, and both 16 centimeters and 20 centimeters are present in the results.
- Test Conclusion: Passed.
#### Test 5: Filter by Product Width Range
- Test Input: Width lower limit of 15 centimeters, upper limit of 20 centimeters, all other filtering conditions are `NULL`.
- Expected Result: The first page returns a maximum of 20 products. All products have a width between 15–20 centimeters, including the upper and lower limits.
- Actual Result: The first page returns 20 products, with widths within the specified range, and both 15 centimeters and 20 centimeters are present in the results.
- Test Conclusion: Passed.
#### Test 6: Filter by Product Height Range
- Test Input: Height lower limit of 4 centimeters, upper limit of 8 centimeters, all other filtering conditions are `NULL`.
- Expected Result: The first page returns a maximum of 20 products. All products have a height between 4–8 centimeters, including the upper and lower limits.
- Actual result: The first page returned 20 items, all within the specified range, and both 4 centimeters and 8 centimeters were included in the results.
- Test conclusion: Pass.

### Q06 Sales Summary and Trends
#### Statistical Scope
The date range is determined based on the order placement time, covering the entire period from the start to the end date. The query first filters the orders and then groups them according to the selected granularity. Groups without matching orders will not appear in the results. 
| Granularity | Meaning of `period_start` |
| --- | --- |
| `summary` | Displays `NULL`, indicating that the entire date range has been combined into one row. |
| `day` | The date when this group of orders was placed. |
| `week` | This natural week starts on Monday, and the period from Monday to Sunday constitutes one group. |
| `month` | The first day of the current calendar month. |
The `period_start` for weeks and months serves as the grouping label. The initial and final cycles only count the orders that fall within the selected date range, so the labels may precede the start date of the filter. For example, when filtering starts from `2018-07-29`, the week labeled `2018-07-23` only includes orders on `2018-07-29`.
Order counts are deduplicated by order ID, and the number of sold items is counted by the product detail rows. The total sales amount and shipping fees are summed up from the prices and shipping fees in the product detail rows. The average order amount per product is calculated by dividing the total sales amount by the number of orders, rounded to two decimal places. When the order status is left blank, it defaults to excluding `canceled`, or the status can be explicitly filtered.
| --- | --- | --- | --- | --- | --- |
| 1. Interval Summary | 2018-08-28 to 2018-08-29 | `summary` | All States | Default | Return 1 row, `period_start` is `NULL`. During the same period, 58 orders were made and 8 were cancelled, resulting in 50 orders. OK. |
| 2. Daily Summary | From 2018-08-28 to 2018-08-29 | `day` | All States | Default | Each day returns 1 row. The total of order numbers, sold items, product sales amount and shipping fees are all summed up and are consistent with Test 1. Passed. |
| 3. Summarized by natural week | From 2018-07-29 to 2018-08-12 | `week` | All states | Default | Return 3 rows, with group labels all being Monday. After extracting based on the date range, the three groups respectively cover the day of 07-29, the period from 07-30 to 08-05, and the period from 08-06 to 08-12. OK. |
| 4. Summarized by natural month | From 2018-07-29 to 2018-08-12 | `month` | All states | Default | Return 2 rows, separately calculating from 07-29 to 07-31 and from 08-01 to 08-12. The four aggregable indicators are consistent with Test 3. Approved. |
| 5. Filter by customer state | 2018-08-28 to 2018-08-29 | `summary` | `SP` | Default | Return 1 row. 48 orders in the `SP` state minus 5 cancelled orders result in 43 orders. OK. |
| 6. Only count cancelled orders | 2018-08-28 to 2018-08-29 | `summary` | All states | `canceled` | Returned 1 row, a total of 8 cancelled orders. OK. |
| 7. Combine and filter customer states and order statuses | 2018-08-28 to 2018-08-29 | `summary` | `SP` | `canceled` | Returns 1 row, a total of 5 orders from the `SP` state that were canceled. Approved. |
| 8. Start and end date are the same day | 2018-08-29 | `summary` | All states | Default | Return 1 row, the five indicators are consistent with the 08-29 row of Test 2. Passed. |
#### Actual Results
| Test | `period_start` | Order Count | Sold Items | Sales Amount | Freight | Average Order Amount per Item |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | `NULL` | 50 | 61 | 5219.95 | 663.97 | 104.40 |
| 2 | `2018-08-28` | 39 | 45 | 3673.91 | 447.31 | 94.20 |
| 2 | `2018-08-29` | 11 | 16 | 1546.04 | 216.66 | 140.55 |
| 3 | `2018-07-23` | 184 | 207 | 29652.51 | 4823.60 | 161.15 |
| 3 | `2018-07-30` | 2039 | 2286 | 274389.78 | 49365.77 | 134.57 |
| 3 | `2018-08-06` | 1964 | 2242 | 275772.04 | 49000.98 | 140.41 |
| 4 | `2018-07-01` | 786 | 887 | 112582.07 | 19425.02 | 143.23 |
| 4 | `2018-08-01` | 3401 | 3848 | 467232.26 | 83765.33 | 137.38 |
| 5 | `NULL` | 43 | 52 | 4222.65 | 494.95 | 98.20 |
| 6 | `NULL` | 8 | 0 | 0.00 | 0.00 | 0.00 |
| 7 | `NULL` | 5 | 0 | 0.00 | 0.00 | 0.00 |
| 8 | `NULL` | 11 | 16 | 1546.04 | 216.66 | 140.55 |
The total of tests 3 and 4 is 4,187 orders, 4,735 items, sales amount of 579,814.33, and freight of 103,190.35. When cross-grouping to check the average order amount per item, the total sales amount is divided by the total order count.
In tests 6 and 7, the matching cancelled orders are still included in the order count. These two sets of orders have no matching rows in the item detail table, so the number of items, sales amount, and freight are all shown as 0.

### Q11 Performance Compliance
#### Statistical Criteria
- The date range is filtered by the order placement time, covering the entire day from the start to the end date.
- The status of valid delivered orders is `delivered`, and both the estimated delivery time and the actual delivery time have values.
- Orders with actual delivery times no later than estimated delivery times are considered on time; otherwise, they are considered delayed. The delay rate is the number of delayed orders divided by the number of valid delivered orders.
- The average delivery duration is calculated based on valid delivered orders, taking the average number of days from order placement to actual delivery. If there are no valid delivered orders, the delay rate and average delivery duration are both `NULL`.
- Un-delivered orders are counted by status, including `canceled`. The 5 un-delivered orders in this SP state detail are all canceled orders.
- In the overall summary mode (`@group_by='overall'`), the `customer_state` in the SQL result is `NULL`, indicating that this row summarizes the orders within the selected date and customer state range. The system page hides the "Customer State" column in this mode and displays "Overall Performance Compliance" at the top of the table.
- In the state summary mode (`@group_by='state'`), each row corresponds to one customer state. The system page displays the "Customer State" column. When `@customer_state='SP'` is set, only orders from the SP state are summarized.
#### Q11-1 Performance Summary
The order dates for the three use cases are all from `2018-08-28` to `2018-08-29`.
| Use Case | Test Input | Expected Result | Actual Result | Conclusion |
| --- | --- | --- | --- | --- |
| Test 1: Overall Summary | `@group_by='overall'`, `@customer_state=NULL` | Returns 1 row, `customer_state` is `NULL`. The number of undelivered orders is 8, and the sum of on-time and delayed orders equals the number of validly delivered orders. | Valid deliveries: 50, on-time: 49, delayed: 1, undelivered: 8. The delay rate is 2.00%, and the average fulfillment duration is 1.76 days. | Passed |
| Test 2: By Customer State Summary | `@group_by='state'`, `@customer_state=NULL` | The total number of orders for each state is consistent with Test 1. | Returns 7 state-level groups. The total number of valid deliveries, on-time, delayed, and undelivered orders are 50, 49, 1, and 8 respectively. `CE` and `DF` have no valid deliveries, and both ratio and duration indicators are `NULL`. | Passed |
| Test 3: Filter SP State | `@group_by='state'`, `@customer_state='SP'` | Only returns 1 row, the indicators are the same as the `SP` row in Test 2. | Valid deliveries: 43, on-time: 42, delayed: 1, undelivered: 5. The delay rate is 2.33%, and the average fulfillment duration is 1.77 days. | Passed |
#### Q11-2 Delayed Order Details
- Test 1 Input: Order date from `2018-08-28` to `2018-08-29`, customer state as `SP`.
- Expected result: Returns 1 delayed order, consistent with the SP state summary in Q11-1. The actual delivery time is later than the expected delivery time.
- Actual result: Returns 1 order from the SP state. The expected delivery time is `2018-08-31 00:00:00`, and the actual delivery time is `2018-08-31 02:03:50`, with a difference of 2 hours 3 minutes 50 seconds, approximately 0.09 days.
- Test conclusion: Passed.
#### Q11-3 Undelivered Order Details
- Test 1 Input: Order date from `2018-08-28` to `2018-08-29`, customer state as `SP`.
- Expected result: Returns 5 undelivered orders, consistent with the SP state summary in Q11-1, sorted from newest to oldest.
- Actual result: Returns 5 orders, all from the SP state, with status `canceled`. The order dates are within the selected date range, and the sorting is as expected.
- Test conclusion: Passed.

### Q09 Seller Performance Ranking
All four sets of tests were filtered based on the order placement date, ranging from `2018-07-01` to `2018-08-31`, inclusive of the start and end dates.
The seller decides on the ranking range.
When specifying the seller ID, the query first calculates the ranking within this range and then returns the records of the specified seller.
| Use Case | Test Input | Expected Result | Actual Result | Conclusion |
| --- | --- | --- | --- | --- |
| Test 1: National Sales Ranking | `@rank_by='sales'`, State and Seller ID are `NULL` | The maximum number of returned items on the first page is 20, ranked by descending order of sales amount. | Returns 20 items, ranked by descending order of sales amount, and the sales amount of the first place is 34,256.86. | Passed |
| Test 2: National Associated Order Count Ranking | `@rank_by='orders'`, State and Seller ID are `NULL` | The maximum number of returned items on the first page is 20, ranked by descending order of associated order count. | Returns 20 items, ranked by descending order of associated order count, and the first place has 385 associated orders. | Passed |
| Test 3: SP State Sales Ranking | `@rank_by='sales'`, State is `SP`, Seller ID is `NULL` | Only display SP state sellers and re-rank by state sales. | Returns 20 records of SP state. Seller `4869f7a5dfa277a7dca6462dcf3b52b2` has a sales amount of 22,975.60, and its ranking changes from national 5th to state 3rd. | Passed |
| Test 4: Query the State Rank of a Specified Seller | `@rank_by='sales'`, State is `SP`, Seller ID is `4869f7a5dfa277a7dca6462dcf3b52b2` | Only return one row of the specified seller, with sales amount, associated order count, and rank consistent with Test 3. | Returns 1 row, sales amount is 22,975.60, associated order count is 137, and ranks 3rd. | Passed |

## Expanded Query
### Q02 Order Status Analysis
#### Test 1: SP State Order Status
- Test Input: `@customer_state='SP'`.
- Expected Result: 43 delivered orders, 5 canceled orders, last row totals 48 orders.
- Actual Result: 43 delivered orders (89.58%), 5 canceled orders (10.42%). The last row `Total` is 48 orders (100.00%).
- Test Conclusion: Passed.
#### Test 2: National Order Status
- Test Input: `@customer_state=NULL`.
- Expected Result: 50 delivered orders, 8 canceled orders, last row totals 58 orders.
- Actual Result: 50 delivered orders (86.21%), 8 canceled orders (13.79%). The last row `Total` is 58 orders (100.00%).
- Test Conclusion: Passed. 

### Q07 Regional Sales Analysis
All five tests are filtered by order placement time, with the date range being `2018-08-28` to `2018-08-29`, including the entire day of the start and end dates. The query first aggregates the sales amount of goods by order, and then counts the number of orders, sales amount, and average order amount of goods by the state where the customer is located. The average order amount is the sales amount of goods in the state divided by the number of orders. When the order status is `NULL`, it defaults to excluding `canceled`. 
#### Test 1: View National State Rankings by Sales Amount
- Test Input: `@customer_state=NULL`, `@order_status=NULL`, `@rank_by='sales'`.
- Expected Result: States are ranked by descending order of sales amount. State `SP` ranks 1st. The total number of orders and sales amount for each state should be consistent with the national summary in Q06.
- Actual Result: `SP`, `PR`, `RJ`, `RS`, `MG` rank 1st to 5th respectively. State `SP` has 43 orders, with a sales amount of 4,222.65 and an average order amount of 98.20, which is consistent with the national summary of Q06. The total number of orders across the country is 50, with a sales amount of 5,219.95, which is also consistent with the national summary in Q06.
- Test Conclusion: Pass.
#### Test 2: View National State Rankings by Order Quantity
- Test Input: `@customer_state=NULL`, `@order_status=NULL`, `@rank_by='orders'`.
- Expected Result: States are ranked by descending order of order quantity. States with the same order quantity are tied.
- Actual Result: `SP`, `RJ`, `PR` rank 1st to 3rd with 43, 3, and 2 orders respectively. `MG` and `RS` each have 1 order and are tied for 4th.
- Test Conclusion: Pass.
#### Test 3: View National State Rankings by Average Order Amount
- Test Input: `@customer_state=NULL`, `@order_status=NULL`, `@rank_by='average'`.
- Expected Result: States are ranked by descending order of average order amount. `PR` ranks 1st, `SP` ranks 3rd.
- Actual Result: `PR`, `RS`, `SP`, `RJ`, `MG` rank 1st to 5th respectively. `PR` has an average order amount of 293.50 and `SP` has 98.20.
- Test Conclusion: Pass.
#### Test 4: Query the National Rank of State SP
- Test Input: `@customer_state='SP'`, `@order_status=NULL`, `@rank_by='average'`.
- Expected Result: Only return one row for State `SP`, the statistics are consistent with Test 3, and retain the 3rd place nationally.
- Actual Result: Only return State `SP`, with 43 orders, sales amount of 4,222.65, and average order amount of 98.20, and it remains the 3rd nationally.
- Test Conclusion: Pass.
#### Test 5: View National State Rankings by Canceled Orders
- Test Input: `@customer_state=NULL`, `@order_status='canceled'`, `@rank_by='orders'`.
- Expected Result: State `SP` has 5 orders, ranks 1st. `CE`, `DF`, `MG` each have 1 order and are tied for 2nd. Total 8 orders, consistent with the national order status statistics in Q02.
- Actual Result: 4 states are returned, with the order quantity and ranking consistent with expectations. The sales volume of goods and the average order amount of goods in the four states were both 0.00, which was consistent with the aggregated result of cancelled orders in the same period of Q06.
- Test conclusion: Pass.

### Q08 Payment Method and Installment Analysis
All three groups of tests were filtered based on the order time, with the date range being from `2018-08-28` to `2018-08-29`, covering the entire day of the start and end dates.
The query was grouped by payment method and the number of installments.
The number of payment records was counted by detail rows, and the order number was deduplicated within each group.
The same order could appear in multiple groups.
The percentage of the amount was calculated using the filtered total payment amount as the denominator, and each group was rounded to two decimal places independently.
#### Test 1: Summarize all payment methods and installment tiers
- Test input: `@payment_type=NULL`, `@min_installments=NULL`, `@max_installments=NULL`.
- Expected result: Grouped by payment method and the number of installments, sorted by payment amount in descending order. The sum of the percentages in each group should be approximately 100%.
- Actual result: Returned 13 groups, with the total percentage summing up to 99.99%. The 1-period installment group of `voucher` had 10 payment records and 8 deduplicated orders, with a payment amount of 1,834.27, accounting for 24.14%.
- Test conclusion: Passed.
#### Test 2: Filter for credit card 2 to 4 installments
- Test input: `@payment_type='credit_card'`, `@min_installments=2`, `@max_installments=4`.
- Expected result: Only return the 2, 3, and 4 installments of credit card groups, with the amount percentage calculated based on the filtered payment total.
- Actual result: Returned 2, 4, and 3 installments in descending order of amount, with payment amounts of 1,492.58, 260.50, and 187.25 respectively, totaling 1,940.33. The corresponding percentages were 76.92%, 13.43%, and 9.65%.
- Test conclusion: Passed.
#### Test 3: Return a payment total of 0
- Test input: `@payment_type='not_defined'`, `@min_installments=NULL`, `@max_installments=NULL`.
- Expected result: Returned 1 group with a payment amount of 0.00. The filtered payment total was 0, and the amount percentage was `NULL`.
- Actual result: Returned 1 row, with a payment method of 1 installment, 2 payment records and 2 deduplicated orders, a payment amount of 0.00, and an amount percentage of `NULL`.
- Test conclusion: Passed.

### Q10 Customer Satisfaction and Low Rating Orders
Each use case was filtered by the creation date of the evaluation, ranging from `2018-08-28` to `2018-08-29`, covering the entire day of the start and end dates. The statistical unit was the evaluation record.
#### Q10-1 Evaluation Summary
##### Test 1: Summarize all valid evaluations
- Test input: Rating range, order status, and customer state were all `NULL`.
- Expected result: 6 rows including 1–5 stars and 'Total', totaling 842 evaluations, with an average rating of 4.34.
- Actual result: The number of 1–5 star evaluations were 56, 17, 59, 166, and 544 respectively. The last row 'Total' was 842 evaluations (100.00%), with an average score of 4.34.
- Test conclusion: Passed.
##### Test 2: Summarize low-rated evaluations for orders delivered in SP state
- Test input: Ratings of 1–2 stars, order status of 'delivered', and customer state of 'SP'.
- Expected result: 25 1-star evaluations, 7 2-star evaluations, 0 3–5 star evaluations in total, 32 evaluations in total, with an average rating of 1.22.
- Actual result: 25 1-star evaluations (78.13%), 7 2-star evaluations (21.88%), 0 3–5 star evaluations. 'Total' was 32 evaluations (100.00%), with an average rating of 1.22. The breakdown percentages were rounded and summed to 100.01%.
- Test conclusion: Passed.
The SQL result's 'avg_score' is provided only in the 'Total' row. The display convention on the system page is to show the star rating, evaluation count, and percentage in a table, and separately display the average score below the table.
#### Q10-2 Low Rating Evaluation Details
##### Test 1: Query low-rated evaluations for orders delivered in SP state
- Test input: Ratings of 1–2 stars, order status of 'delivered', and customer state of 'SP'.
- Expected result: Return 32 evaluation details, consistent with the summary count of Test 2 in Q10-1.
- Actual result: The first page of phpMyAdmin shows rows 0–24, with a total of 32 rows, consistent with the summary count. It can be seen that the evaluation dates of the details are all within the selected range and the order status is 'delivered'.
- Test conclusion: The total number of details was verified. The star distribution follows the summary result of Test 2 in Q10-1.

### Q12 Best-selling Products and Category Rankings
Tests 1 to 4 are all filtered by the order time, with the date range being from `2018-08-28` to `2018-08-29`, including the entire day of the start and end dates. `@top_n` filters by ranking, retaining tied ranks, so the number of returned rows may exceed N. When `NULL` is taken, all ranks are displayed. The order status is `NULL` when excluding `canceled`.
#### Test 1: View the top 3 products by sales volume
- Test input: `@rank_target='product'`, `@rank_by='units'`, `@top_n=3`, category and order status are both `NULL`.
- Expected result: Retain the top 3 ranks, including all tied 3rd-ranked products.
- Actual result: A total of 6 rows are returned. The 1st-ranked product sold 5 units, the 2nd-ranked sold 3 units, and 4 products each sold 2 units, tied for 3rd place.
- Test conclusion: Passed.
#### Test 2: View the top 3 categories by sales volume
- Test input: `@rank_target='category'`, `@rank_by='sales'`, `@top_n=3`, category and order status are both `NULL`.
- Expected result: Rank by descending order of sales volume for category products, retaining the top 3 ranks.
- Actual result: 3 rows are returned, namely `health_beauty` (1,038.45), `office_furniture` (712.90), and `bed_bath_table` (485.79). Each row summarizes one category, and the `product_id` in the original SQL result is `NULL`. The system page can hide the `product_id` column in the category list.
- Test conclusion: Passed.
#### Test 3: Filter products by original category name
- Test input: `@rank_target='product'`, `@category='informatica_acessorios'`, `@rank_by='sales'`, `@top_n=NULL`, `@order_status=NULL`.
- Expected result: Return all product rankings within this category, with the category displayed as `computers_accessories`.
- Actual result: 4 products are returned, all with the category `computers_accessories`, sales amounts are 249.90, 84.99, 19.00, and 14.99 respectively, ranked 1st to 4th.
- Test conclusion: Passed.
#### Test 4: Query the list of canceled orders' products
- Test input: `@rank_target='product'`, `@rank_by='sales'`, `@order_status='canceled'`, category and Top N are both `NULL`.
- Expected result: For the 8 canceled orders in the same period, no matching product details are found, and the list returns 0 rows.
- Actual result: The query executes normally and returns 0 rows, consistent with the number of product details in Q06 test 6.
- Test conclusion: Passed.
#### Test 5: Ranking of Cancelled Order Items by Total Quantity Over the Entire Date Range
- Test Input: The order date range is from `2016-09-05` to `2018-10-17`, `@rank_target='product'`, `@rank_by='units'`, `@order_status='canceled'`, and both `@category` and `@top_n` are `NULL`.
- Expected Result: Ranking of cancelled order items by aggregated quantity of each product, in descending order of quantity. In case of ties in quantity, display all ranks.
- Actual Result: The list contains 436 entries. Each of the two products has 6 cancelled order items, tied for 1st place. Products with 5 units tied for 2nd place.
- Scope Explanation: `units_sold` in this scenario represents the quantity of cancelled order items, while `product_sales` represents the amount of these items. Cancelled orders without detailed items do not appear on the list.
- Test Conclusion: Passed.


## Transaction and Automatic Recovery Demonstration
- Test Environment: Local MariaDB, database as `olist_db`. Run the Python script in XAMPP Shell and execute the rollback test SQL in phpMyAdmin.
- Demonstration Order: `d3c8851a6651eeff2f73b0e011ac45d0`. Run `python reset_demo_data.py` to confirm that the initial state is `processing` and the exit code is `0`.
| --- | --- | --- | --- |
| Submit Transaction | Run `python -u test_demo_reset.py`, modify the order status and execute `COMMIT` | After submission, read `shipped` | Passed |
| Automatic Recovery | Called by the test script `reset_demo_data.py --apply`, then query the order status | The status is restored from `shipped` to `processing`, the automatic test shows `PASS`, and the exit code is `0` | Passed |
| Rollback Transaction | Enable transactions in phpMyAdmin, change the status to `shipped`, execute `ROLLBACK` and then query again | The initial status is `processing`, before rollback it was `shipped`, and after rollback it is `processing` | Passed |
