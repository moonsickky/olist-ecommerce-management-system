# Olist Business SQL Evaluation and Actual Test Results

## 1. Query Accuracy of Business

### 1.1 Testing Method

In the MariaDB where the same Olist data has been imported, run `test_queries.sql` according to the parameters recorded in `test_results.md`. Check the returned row count, filtering range, sorting, grouping, and summary values item by item. For expected empty cases, they should execute normally and return 0 rows. For key indicators, conduct independent verification using simplified SQL, or compare the outputs of different queries under the same date and order status criteria for cross-validation.

### 1.2 Representative Verification Results


| Verification Item | Verification Method | Recorded Result |
| --- | --- | --- |
| Q02 National Order Status | Count the orders by status based on the order date from the "orders" table, and verify the total sum | From August 28th to 29th, 2018, there were a total of 58 orders, among which 50 were delivered and 8 were cancelled |
| Q06 & Q07 Sales Statistics | Sum up the number of orders and sales amounts for each state in Q07, and compare them with the national summary of Q06 in the same date and status口径 | Both are 50 orders， and the sales amounts are all 5，219.95 |
| Q03 Customer Associated Orders | Compare the number of associated orders in the details with the rows in the Q03-3 order list using the same `customer_unique_id` | All sample customers have 1 order |

1.3 Replication Example

The independent verification query for Q02 is as follows:

```sql
SELECT order_status, COUNT(*) AS order_count
FROM orders
WHERE order_purchase_timestamp >= '2018-08-28'
  AND order_purchase_timestamp < '2018-08-30'
GROUP BY order_status;
```

## 2. SQL Query Performance Evaluation

### 2.1 Evaluation Method

**1. Evaluation Object and Grouping:**
In the local MariaDB database `olist_db`, using phpMyAdmin, measure the execution time of four business queries in two scenarios: when the joint index `idx_orders_status_date (order_status, order_purchase_timestamp)` is available and when it is not. 

The former is called the "Index Available Group": the index has been created and the optimizer can decide whether to use it; the latter is called the "Control Group": Q01, Q02, and Q06 take the initial state before creating the index, Q07 re-tests when the index already exists, and the control group uses `IGNORE INDEX` to force the optimizer to ignore this index.

**2. Fixed Conditions:**
The order date of the four queries is uniformly set from 2018-08-01 to 2018-08-31 (including the start and end dates for the entire day). Other parameters are as shown in the following table. Before submitting each query, execute the corresponding `SET` statement to uniformly set the character set, time zone, and other session environments; except for the tested index, the data content, client, sorting method, and pagination settings remain unchanged throughout the process. 

| Query | SQL Source | Other Fixed Parameters |
| --- | --- | --- |
| Q01 Order List | `olist_queries.sql` | `delivered`, both Order ID and Customer ID are `NULL`, retain original sorting and `LIMIT 20 OFFSET 0` |
| Q02 Order Status Analysis | `olist_extra_queries.sql` | Customer state is `NULL`, count all order statuses |
| Q06 Sales Summary | `olist_queries.sql` | `delivered`, customer state is `NULL`, granularity is `summary` |
| Q07 Regional Sales Analysis | `olist_extra_queries.sql` | `delivered`, customer state is `NULL`, rank by product sales volume |

**3. Execution Order:**
① For Q01, Q02, and Q06, first use `SHOW INDEX FROM orders` to confirm the initial index status. Run the original SQL before creating the index, and record the result in the control group; run the same SQL after creating the index, and record the result in the index available group. For Q07, perform supplementary tests when the index already exists. Normal queries are recorded in the index available group, and the rewrite query with `FROM orders AS o IGNORE INDEX (idx_orders_status_date)` is recorded in the control group. ② Only execute `EXPLAIN` once for each group, recording `type`, `key`, `rows`, and `Extra`. ③ Then enter the timing stage. Only run the SQL itself, without triggering `EXPLAIN`; use one warm-up and five formal measurements. Take the median of the five formal records as the median time of this group. ④ The time consumption and verification of the page results are separately counted and not included in the above median time.

**4. Verification and Calculation:**
First, verify item by item whether the business results returned by the two groups are consistent. Confirm that the measurement standards are comparable before comparing the median time. The time consumption change rate = (median time of the index available group - median time of the control group) ÷ median time of the control group × 100%. A positive value indicates that it is slower in the index available scenario, and a negative value indicates that it is faster.

### 2.2 Performance Measurement Results

The following results show the actual measurement times of four business SQL queries in the local MariaDB environment and under the parameters of this test, as well as the usage of the target index. 

| Query | Average Time of Control Group (seconds) | Average Time of Index-Available Group (seconds) | Median Time Comparison (seconds) | Time Change |
| --- | --- | --- | --- | --- |
| Q01 | 0.1557, 0.1022, 0.1115, 0.1156, 0.1149 | 0.2164, 0.1851, 0.1996, 0.1668, 0.1674 | 0.1149 → 0.1851 | Increased by 61.10% |
| Q02 | 1.3838, 1.4808, 1.4341, 1.4507, 1.5329 | 1.8918, 1.6498, 1.6489, 1.6760, 1.6782 | 1.4507 → 1.6760 | Increased by 15.53% |
| Q06 | 0.1920, 0.1917, 0.2336, 0.2314, 0.2033 | 1.0056, 0.9666, 0.9995, 1.0002, 0.9286 | 0.2033 → 0.9995 | Increased by 391.64% |
| Q07 (Control group uses `IGNORE INDEX`) | 1.0782, 0.9792, 0.8620, 0.8199, 0.8806 | 2.2191, 1.9998, 2.1092, 1.9662, 1.8992 | 0.8806 → 1.9998 | Increased by 127.10% |

| Query | `orders` Execution Plan (type / key / rows / Extra of `EXPLAIN`) | Query Result Verification |
| --- | --- | --- |
| Q01 | Control group: `ALL`, `key=NULL`; Indexable group: `range`, `key=idx_orders_status_date`. Estimated number of rows: 104,477 → 12,064, a reduction of approximately 88.45%. Both groups show `Using filesort`. | Both groups returned 20 rows, and the orders were consistent. |
| Q02 | In both groups, the two access branches of `orders` are both set to `ALL` and `key=NULL`, and the estimated value of `rows` for each branch is 104,477. | The number and proportion of each status are consistent. There are a total of 6,512 transactions, of which 6,351 have been delivered. |
| Q06 | Control group: `ALL`, `key=NULL`; Indexable group: `range`, `key=idx_orders_status_date`. Estimated `rows` value: 104,477 → 12,064, a reduction of approximately 88.45%. Both groups show `Using filesort`, and the indexable group also shows `Using index condition`. | Consistent summary: 6,351 orders, 7,142 items of goods, sales revenue of goods R$838,576.64, shipping cost R$146,915.00, average amount per item R$132.04. |
| Q07 | Control group: `ALL`, `key=NULL`; Indexable group: `range`, `key=idx_orders_status_date`. Estimated `rows` value: 104,477 → 12,064, a reduction of approximately 88.45%. Both groups show `Using temporary` and `Using filesort`, and the indexable group also shows `Using index condition`. | The results were consistent row by row, including the number of orders by each state, sales of goods, average amount per order, and ranking. |

### 2.3 Conclusion

Under the local MariaDB environment and the parameters used in this test, the median execution times of the four queries in the index-usable group were all higher than those in the control group. The median execution times of Q01, Q02, Q06, and Q07 increased by 61.10%, 15.53%, 391.64%, and 127.10% respectively.

`EXPLAIN` shows that Q01, Q06, and Q07 performed a full table scan on `orders` in the control group (`ALL`), and used the combined index `idx_orders_status_date` for range reading in the index-usable group (`range`). The optimizer estimated the number of rows to be checked decreased from 104,477 to 12,064, a reduction of approximately 88.45%. Both groups still required additional sorting (`Using filesort`). In this actual test, the reduction in the estimated number of checked rows did not result in shorter median execution times.

Q02 performed a full table scan on `orders` in both groups, and the `key` was `NULL` in both cases. The estimated number of checked rows for each access branch was 104,477 in both groups. Neither group used the target index, so the current test results are insufficient to attribute the difference in median execution times between the two groups to this index.
