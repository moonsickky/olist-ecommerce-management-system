# Olist Core Query SQL

`olist_queries.sql` provides MariaDB test examples for core queries and the query logic required for interface access. The script includes Q01, Q03, Q04, Q05, Q06, Q11, and Q09.

## Execution Method

1. Connect to the MariaDB instance where the tables have been created and the Olist data is imported. Both the local database and the shared database of the team can be used. When building the database locally, use the script for table creation and data import of the project.
2. At the beginning of the script, use `USE olist_db;` `。 If the actual database name is different, change this line to the corresponding database name.
3. Run the following command in the MariaDB command line, replacing the path with the actual path of the file. You can also copy and run a single section and execute the `SET` that this section depends on at the same time.

   ```sql
   SOURCE C:/projects/olist/olist_queries.sql
   ```

The status correction for Q01 is a temporary demonstration. Please execute the creation, update, and verification in sequence within the same database session. The target for the update is `q01_order_status_demo`, and the demo account must have the permission to create temporary tables.

## Connection Instructions

The `SET` in the script are manual test values. During connection, the values filled in by the user or selected by the program will be passed in. Optional filtering can be left blank by passing SQL `NULL`. Queries with `LIMIT 20 OFFSET 0` will default to displaying the first page.
| --- | --- |
| Q01 Order Inquiry and Details | Filter by order ID, customer record ID, order date, or status. After clicking on an order, pass the `order_id` of that row to the detail query. |
| Q03 Customer Information | Browse by state or city, select the record and then pass the `customer_id` to query the information. When clicking "View Associated Orders", pass the `customer_unique_id` in the data. The `order_id` in the order list can be opened for Q01 details. |
| Q04 Seller Information | Browse by state or city, select the seller and then pass the `seller_id` to query the information and the number of associated orders. The regional ranking list can switch the statistical level by using `state` or `city`. |
| Q05 Product Information | You can filter by product ID, category, weight and size. The category drop-down box displays the translated category names, and the original category key is sent during the query. |
| Q06 Sales Summary and Trends | Granularity is `summary`, `day`, `week`, or `month`. The trend chart uses `period_start`, `order_count`, and `product_sales`. When the status is left blank, cancelled orders are automatically excluded. |
| Q11 Performance of Fulfillment | When clicking on the number of delayed or undelivered orders, the aggregated order date is used. When summarizing by state, the state of the clicked row is passed. When summarizing overall, the current state filter is used. Clicking on the `order_id` in the details opens the Q01 details. |
| Q09 Seller Performance | Rank by sales using 'sales', or by the number of associated orders using 'orders'. When entering the seller ID, display the ranking of this seller within the selected date range and state area. |
