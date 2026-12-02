# Olist Query SQL

## File Description

| File  | Purpose |
| --- | --- |
| `olist_queries/olist_queries.sql` | Core queries, including Q01, Q03, Q04, Q05, Q06, Q09 and Q11. |
| `olist_queries/olist_extra_queries.sql` |  Extended queries, including Q02, Q07, Q08, Q10 and Q12. |
| `test_queries/test_queries.sql` | Test scripts organized by query number and test case number. |
| `test_queries/test_results.md` | Records the test inputs, expected results, actual results and conclusions. |
| `evaluation_method_revised.md` | Verify the correctness of business queries and evaluate the joint index based on the actual execution time and the execution plan. |


## Operation Mode

First, start MariaDB and confirm that the tables have been created and the Olist data has been imported. If the actual database name is different, adjust the `USE olist_db;` in the script and the `-D olist_db` in the command accordingly.


### 1. Batch Execution of XAMPP Shell

Start the MySQL service in the XAMPP control panel and open the **Shell**. The following commands are executed in the `#` prompt of the XAMPP Shell. The Shell is a command-line window, and `mysql` is the client for connecting to MariaDB. If you run the connection command alone and see `MariaDB [olist_db]>`, you have entered the database interactive interface. Replace the example root path with your actual path. If the database account requires a password, add `-p` in the `mysql` command.。

**1. Execute core queries and extended queries**

```bat
cd /d "C:\projects\olist_sql_queries\olist_queries"

mysql --default-character-set=utf8mb4 -u root -h 127.0.0.1 -P 3306 -D olist_db --table < "olist_queries.sql" > "core_run.log" 2>&1
echo %ERRORLEVEL%

mysql --default-character-set=utf8mb4 -u root -h 127.0.0.1 -P 3306 -D olist_db --table < "olist_extra_queries.sql" > "extra_run.log" 2>&1
echo %ERRORLEVEL%
```

**2. Run the test script**

```bat
cd /d "C:\projects\olist_sql_queries\test_queries"

mysql --default-character-set=utf8mb4 -u root -h 127.0.0.1 -P 3306 -D olist_db --table < "test_queries.sql" > "test_run.log" 2>&1
echo %ERRORLEVEL%
```

**3. Verify the results**

Immediately check the exit code after each run. If the exit code is `0`, the client reports the successful execution. If a non-zero exit code is encountered, open the corresponding log and view the first `ERROR` line and the line number. Then compare the results in `test_run.log` with the expected results in `test_results.md`. For test cases with an expected 0 lines, a normal return of an empty result is in line with the expectation. 

If you have already entered the interactive interface `MariaDB [olist_db]>`, you can also execute the script using `SOURCE`. Replace the example path with the actual path of the file. After execution, check if there are any errors in the output.

```sql
SOURCE C:/projects/olist_sql_queries/test_queries/test_queries.sql
```

### 2、phpMyAdmin is running

Start Apache and MySQL in XAMPP, then open [phpMyAdmin](http://localhost/phpmyadmin/), and select `olist_db`. 

- **Run a single test case**: Paste the entire `SET` statements and complete query of the test case in the "SQL" tab and execute them together. Multiple test cases will reuse session variables such as `@start_date` and `@end_date`.
- **Run the entire file**: Select the `.sql` file in the "Import" tab, choose SQL format, and execute.
- **Encountering `#1267` sorting rule conflict**: First, check the sorting rules used for the fields being compared. If the fields use `utf8mb4_general_ci`, add the following line before assigning values to string variables and execute together with the test case.

```sql
SET NAMES utf8mb4 COLLATE utf8mb4_general_ci;
```

The status correction for Q01 uses the temporary table `order_status_demo`. The temporary table is created, updated and verified sequentially within the same database session. The demo account must have the permission to create temporary tables.

## Connection Instructions

In the script, `SET` represents the manually tested values. During the connection process, the values filled in by the user or selected by the program are passed in. Optional filtering can leave the fields blank and pass in SQL `NULL`. Queries with `LIMIT 20 OFFSET 0` default to displaying the first page.

### Core Query

| Query | Input and Access Method |
| --- | --- |
| Q01 Order Inquiry and Details | Filter by order ID, customer record ID, order date, or status. After clicking on an order, pass the `order_id` of that row to the detail query. |
| Q03 Customer Information | By state, you can further narrow the scope by city. Select the record and then pass the `customer_id` to query the information. When clicking "View Associated Orders", pass the `customer_unique_id` in the data. The `order_id` in the order list can be opened for Q01 details. |
| Q04 Seller Information | By state for browsing, the scope can be further narrowed by city. After selecting a seller, the `seller_id` can be used to query information and the number of associated orders. The regional ranking list uses `state` or `city` to switch the statistical level. When ranking by state, the city column is hidden on the page. |
| Q05 Product Information | You can filter by product ID, category, weight and size. The category drop-down box displays the translated category names, and the original category key is sent during the query. |
| Q06 Sales Summary and Trends | Supports `summary`, `day`, `week`, and `month`. Specific measurement methods are described in the following section. When summarizing over an interval, the `period_start` column is hidden on the page, and the "Total for Selected Interval" is displayed. |
| Q11 Performance of Contract Fulfillment | When summarizing overall, the customer state column is hidden on the page. When summarizing by state, this column is displayed. When clicking on the quantity of delayed or undelivered orders, the summary order date is used. When summarizing by state, the state of the clicked row is transmitted. When summarizing overall, the current state is used for filtering. Clicking on `order_id` in the details opens the Q01 details. |
| Q09 Seller Performance | Rank by sales using 'sales', or by the number of associated orders using 'orders'. When entering the seller ID, display the ranking of this seller within the selected date range and state area. |


#### Q06 Statistical Scope of Sales Summary and Trends

The query is first filtered by the order placement time, including the entire period from the start to the end date, and then grouped by the selected granularity. 

| `@granularity` | The meaning of `period_start` |
| --- | --- |
| `summary` | Displays `NULL`, indicating that this row represents the overall summary of the selected range. |
| `day` | Corresponding order date. |
| `week` | A natural week starts on Monday, and the week consists of Monday through Sunday. |
| `month` | The first day of the natural month. |


The `period_start` for weeks and months serves as the grouping label. The initial and final periods only calculate the orders within the selected date range. Periods without matching orders will be omitted. For example, when filtering from `2018-07-29` to `2018-08-12` and summarizing by week, the first row labeled `2018-07-23` only counts the orders on `2018-07-29`. 

Order counts are deduplicated by order ID, and the number of sold items is counted by the detail rows of the goods. The total sales amount and shipping fees are summed up separately for the goods' prices and shipping fees. The average order amount per item is calculated as the total sales amount divided by the number of orders, rounded to two decimal places. When the order status is left blank, it defaults to excluding `canceled`, but this can also be explicitly filtered by a specific status.

### Expanded Query

| Query | Input & Access Method |
| --- | --- |
| Q02 Order Status Analysis | Filter by order date and optional customer state. The example is `SP`, and when the state is set to `NULL`, it calculates the total for the entire country. The last row `Total` includes cancelled orders. |
| Q07 Regional Sales Analysis | Calculate the number of orders, total sales amount, and average order amount per item for each state based on the order date. You can switch the ranking indicators by using `orders`, `sales`, or `average`. When specifying a state, it will display the national ranking of that state. When leaving the status field blank, it will default to excluding cancelled orders. |
| Q08 Payment Method and Installment Analysis | Filter by order date, and payment methods and installment limits can be selected. The proportion of the amount is calculated based on the total payment amount after filtering, and when the total amount is 0, it displays `NULL`. Each group is deduplicated by order ID, and the same order may appear in multiple groups. |
| Q10 Customer Satisfaction and Low Rating Orders | Filter by evaluation creation date, with options for rating range, order status, and customer state. The evaluation summary table shows the first three columns. The `avg_score` is read from the `Total` row and placed below the table. The low rating details display 1-2 star evaluations, and the Q01 details can be opened by clicking on `order_id`. |
| Q12 Best-selling Products and Categories Ranking | Switch the list by using `product` or `category`, and switch the ranking indicator by using `units` or `sales`. Pass the original category key for category filtering. Top N retains tied rankings, and the results may exceed N rows. The `product_id` column is hidden in the category list. When explicit filtering cancels an order, the quantity and amount come from the details of the cancelled order's products. |
