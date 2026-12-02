
# Olist Database Design and Implementation Guide

**Project:** Olist-Based E-Commerce Order and Fulfillment Management System

**Course:** DSC5003 - Storing and Retrieving Data

**Project Track:** Track 1 - Database Application Development

**Module:** Database Design, Implementation and Optimization

**Responsible Member:** Member A

---

## 1. Project Overview

This project is based on the Brazilian E-Commerce Public Dataset provided by Olist, and aims to design and implement an e-commerce order and fulfillment management system.

The system is primarily targeted at e-commerce platform operators and supports the following functions:

- Order information query, filtering, and management
- Customer information and historical order query
- Product and seller information query
- Payment record and customer evaluation query
- Product category and sales performance statistics
- Delivery fulfillment performance analysis
- Business analysis and data visualization based on SQL

This project uses the relational database management system MariaDB, and utilizes SQL for data storage, retrieval, join queries, and transaction processing.

The system is mainly composed of the following modules:

1. Database Layer: Relational schema, data import, and integrity constraints
2. Backend Layer: Database query interface based on FastAPI
3. Frontend Layer: Order management and business analysis interface
4. Analytics Layer: SQL query and business statistics analysis

This document focuses on the database design, data import, integrity verification, transaction testing, and index optimization work carried out by Member A.

---

## 2. Core Entities


The core ER model of the database consists of the following 8 entities:


1. Customer (Customer)
2. Order (Order)
3. Order Item (Order Detail)
4. Product (Product)
5. Seller (Seller)
6. Payment (Payment Record)
7. Review (Order Review)
8. Product Category (Product Category Translation)


### 2.1 Customer


Customer is used to store customer basic information, including:


- customer_id
- customer_unique_id
- customer_zip_code_prefix
- customer_city
- customer_state


Among them:


- The "customer_id" serves as the primary key in the database.
- The "customer_unique_id" is used to identify the identity of the same customer across different orders.

### 2.2 Order

Order is used to record the basic information and delivery status of the order, including:


- order_id
- customer_id
- order_status
- order_purchase_timestamp
- order_approved_at
- order_delivered_carrier_date
- order_delivered_customer_date
- order_estimated_delivery_date


### 2.3 Order Item

An Order Item is used to record the details of the goods in an order, including:


- order_id
- order_item_id
- product_id
- seller_id
- shipping_limit_date
- price
- freight_value


An order can contain multiple product details.

### 2.4 Product

Product stores product attributes, including:


- product_id
- product_category_name
- product_name_lenght
- product_description_lenght
- product_photos_qty
- product_weight_g
- product_length_cm
- product_height_cm
- product_width_cm


The field names follow the naming convention used in the original Olist data.

### 2.5 Seller

Seller stores the information of the sellers, including:


- seller_id
- seller_zip_code_prefix
- seller_city
- seller_state


### 2.6 Payment

Payment stores the payment records of the orders, including:


- order_id
- payment_sequential
- payment_type
- payment_installments
- payment_value


One order may correspond to multiple payment records.

### 2.7 Review

Review stores order evaluations, including:


- review_id
- order_id
- review_score
- review_comment_title
- review_comment_message
- review_creation_date
- review_answer_timestamp


2.8 Product Category

The English translation for "Product Category" is: Product Category


- product_category_name
- product_category_name_english


Due to the presence of missing and mismatched data in the original product category information,
this table is mainly used as an auxiliary query and category translation table.

### 2.9 Geolocation Data Processing

The original data of Olist also contains Geolocation data.

This data has the following characteristics:

- Number of original records: 1,000,163
- Number of completely duplicated records: 261,831
- geolocation_zip_code_prefix is not a unique field

Since Geolocation is not a necessary entity for the order management function of this project,
and the postal code prefix cannot be directly used as a unique primary key,
it was not included in the core relational schema.

The original CSV of Geolocation is retained as reference data,
for future geographic analysis functions.


---


## 3. Primary Key Design

In this project, the verified identification fields from the original data are used as the primary keys, and unnecessary proxy primary keys are avoided as much as possible.


| Table | Primary Key |
|---|---|
| customers | customer_id |
| orders | order_id |
| order_items | (order_id, order_item_id) |
| products | product_id |
| sellers | seller_id |
| payments | (order_id, payment_sequential) |
| reviews | (order_id, review_id) |
| product_categories | product_category_name |


### 3.1 Single-field Primary Key


The following table uses a single-field primary key:


- customers
- orders
- products
- sellers
- product_categories


These fields can uniquely identify the corresponding data records.
3.2 Composite Primary Key

Order Item, Payment and Review all use composite primary keys.


**Order Item**


Primary Key:


(order_id, order_item_id)


order_item_id is the serial number of the product details within the same order,
and it can only uniquely identify the order details when combined with order_id.


**Payment**


Primary Key:


(order_id, payment_sequential)


"payment_sequential" is the internal payment sequence number within the order, and it needs to be combined with "order_id" to form a unique identifier.


**Review**


Primary Key:


(order_id, review_id)


This project adopts this composite primary key to maintain consistency with the actual imported data and the relationship schema.

### 3.3 Differences between ER Model and Relationship Schema

This project uses Chen ER Notation to describe conceptual entities and business relationships, and clearly specifies the specific primary key and foreign key fields in the Relational Schema.

Since the conceptual ER model mainly expresses the business relationships between entities,
some foreign key fields are reflected through relationship connections,
and do not necessarily need to be drawn as ordinary entity attributes.

In the actual database implementation,
all the above three composite primary keys have been explicitly declared in the SQL DDL.


- Duplicate Keys = 0
- NULL Keys = 0


All the selected primary keys have been verified through data.

---

## 4. Foreign Key Relationships

In this project, 6 foreign key constraints were actually established in MariaDB.


| Child Table | Foreign Key | Referenced Parent |
|---|---|---|
| orders | customer_id | customers(customer_id) |
| order_items | order_id | orders(order_id) |
| order_items | product_id | products(product_id) |
| order_items | seller_id | sellers(seller_id) |
| payments | order_id | orders(order_id) |
| reviews | order_id | orders(order_id) |


### 4.1 Purpose of Foreign Key Design


Foreign key constraints are mainly used for the following purposes:


1. Ensuring that the customer associated with an order exists.
2. Ensuring that the order details belong to an existing order.
3. Ensuring that the goods referenced in the order details exist.
4. Ensuring that the sellers referenced in the order details exist.
5. Ensuring that payment records correspond to valid orders.
6. Ensuring that evaluation records correspond to valid orders.


These constraints help maintain referential integrity in the database.


### 4.2 Special Cases of Product Category


In the conceptual ER model:


Product — Belongs to — Product Category


Indicates the business relationship between products and product categories.

However, the actual database does not establish foreign keys for the following fields:


products.product_category_name


The reasons are as follows:


- The category names of 610 product records are NULL.
- The non-empty category values of 13 product records cannot be matched with the category translation table. 


In order to preserve the original data and avoid forced deletion or modification of product records,
this project does not impose strict database foreign key constraints on this relationship. 


Therefore:


- Conceptual ER Model: Retain the association of product categories.
- Physical Database: Do not enforce this foreign key.
- Data Processing: Retain the original missing and mismatched data.

### 4.3 Foreign Key Validation Results

Upon checking with validate_data.py:

- Number of foreign key constraints: 6
- Number of isolated records in core foreign key relationships: 0
- Validation of foreign key references: PASS

This indicates that the core reference relationships in the database are in line with expectations.


---


## 5. ER Model Design (ER Model Design)

This project adopts the Chen ER Notation used in the DSC5003 course.

### 5.1 ER Diagram Symbols

The main symbols include:

- Rectangle: Entity
- Diamond: Relationship
- Oval: Attribute
- Underlined Attribute: Key Attribute
- Arrow: Key Constraint
- Double Line: Total Participation

For records that rely on the identification of other entities,
a composite primary key can be used in the relationship schema to achieve unique identification.

This project presents the conceptual ER Diagram as a corresponding but different-level design result alongside the physical Relational Schema.

### 5.2 Core Entities

The conceptual model includes:


- Customer
- Order
- Order Item
- Product
- Seller
- Payment
- Review
- Product Category

5.3 Core Business Relationships

The ER Diagram includes the following 7 main relationships:


1. Customer — Places — Order
2. Order — Contains — Order Item
3. Order Item — Refers to — Product
4. Order Item — Sold by — Seller
5. Order — Has Payment — Payment
6. Order — Has Review — Review
7. Product — Belongs to — Product Category


5.4 Cardinality


| Relationship | Cardinality |
|---|---|
| Customer — Order | 1:N |
| Order — Order Item | 1:N |
| Product — Order Item | 1:N |
| Seller — Order Item | 1:N |
| Order — Payment | 1:N |
| Order — Review | 1:N |
| Product Category — Product | 1:N |


### 5.5 Participation Constraints

According to the actual database design:

- Each Order must be associated with a Customer.
- Each Order Item must be associated with an Order.
- Each Order Item must be associated with a Product.
- Each Order Item must be associated with a Seller.
- Each Payment must be associated with an Order.
- Each Review must be associated with an Order.
- The association between Product and Product Category is an optional relationship.

Therefore, the related sub-entities have necessary participation constraints in the corresponding relationships.

Whether there are payment or review records for an order,
and whether a product has category information,
should be determined based on the actual data situation.
- Cardinality
- Participation


The Physical Relational Schema is mainly used to define: 

- Table structure
- Primary Keys
- Foreign Keys
- Data type
- NULL Constraints
- Indexes


The two expressions have different levels of meaning, but the business connotation should remain consistent.
---

## 6. Data Integrity Check Results (Data Integrity Findings)

### 6.1 Primary Key Validation

Perform uniqueness and non-null validation on the primary keys of 8 core tables.


Result:


- Duplicate Keys = 0
- NULL Keys = 0


Verification successful.


6.2 Foreign Key Validation

The validate_data.py script is used to validate 6 actual foreign key relationships.


Result:


- Foreign Key Constraints = 6
- Orphan Records = 0
- Validation Status = PASS


### 6.3 Data Quality of Product Category

The Products data table contains:

- 610 missing product categories.
- 13 non-empty but unmatchable product category records in the translation table. 

The project chooses to retain the original category information and does not enforce the addition of corresponding foreign key constraints. 

### 6.4 Geolocation Data

The original Geolocation data includes:

- Total Rows = 1,000,163
- Exact Duplicate Rows = 261,831

Since the postal code prefix is not a unique identifier, this data is not directly included in the core relational schema. 

### 6.5 Actual Data Import Results

This project has successfully created and imported 8 core data tables.


| Table | Number of Records |
|---|---:|
| Customers | 99,441 |
| Orders | 99,441 |
| Order Items | 112,650 |
| Products | 32,951 |
| Sellers | 3,095 |
| Payments | 103,886 |
| Reviews | 99,224 |
| product_categories | 71 |
| **Total** | **550,759** |

The data import was accomplished using Python and PyMySQL.

The actual import process includes:

1. Creating the relational database and data tables.
2. Importing CSV data in the order of foreign key dependencies.
3. Checking the actual number of records.
4. Verifying the integrity of primary keys and foreign keys.
5. Checking the data quality of product categories.

All core tables were successfully imported.

6.6 Other Data Quality Findings


**Orders**


Some orders are missing the "time" field:

- order_approved_at: 160 entries missing
- order_delivered_carrier_date: 1,783 entries missing
- order_delivered_customer_date: 2,965 entries missing

These missing values might be related to the order status,
so the relevant orders were not simply deleted.


**Reviews**


There are numerous optional text fields missing in the evaluation data:

- review_comment_title: 87,658 entries missing
- review_comment_message: 58,274 entries missing

These two fields are optional evaluation information.
The missing data does not affect the saving of the basic evaluation records.

### 6.7 Data Validation Summary

Overall validation results:

- 8 core tables were successfully imported.
- The total number of records is 550,759.
- The core primary key validation passed.
- 6 actual foreign key constraints passed validation.
- No isolated core foreign key records were found.
- The original data will be retained for missing and mismatched product categories.


---

## 7. Database Implementation Notes

### 7.1 Implementation Environment

This project has completed the database implementation using the following environment:

- Operating System: macOS
- Database: MariaDB
- Database Environment: XAMPP
- Database Management: phpMyAdmin
- Programming Language: Python
- Database Driver: PyMySQL
- IDE: PyCharm

Database Name:


olist_db


7.2 Database Structure

The database is defined by the schema.sql file:

- 8 core tables
- Primary Keys
- Foreign Keys
- Data type
- NULL Constraints


The field names should be kept as they are in the original Olist data. 

### 7.3 Data Import

The data import is handled by the `import_data.py` script. 

Key features:

- Imports data in the order of foreign key dependencies.
- Uses batch insertion to enhance import efficiency.
- Supports checking the number of imported records.
- Avoids re-importing the complete data table.
- Inspects for abnormal or incomplete import situations.

### 7.4 Data Validation


The `validate_data.py` script is used to verify the following aspects:


- The number of records in the data table
- Foreign key constraints
- Isolated records
- Product category matching


The database validation has been completed and the result is PASS.


### 7.5 Transaction Operation Testing


This project tested database transaction operations, including:


- UPDATE
- COMMIT
- ROLLBACK


Verify transaction behavior by modifying order status.

Test process includes:

1. Query the original order status.
2. Change the test order from "processing" to "shipped".
3. Save the modification using COMMIT.
4. Verify the update result by querying.
5. Use the recovery program to restore the order to its original state.

In addition, ROLLBACK was also verified separately. It can undo uncommitted modifications.

### 7.6 Demonstration of Data Recovery

To avoid permanently modifying the original order data during the demonstration process,
the project created the following script:


- reset_demo_data.py
- test_demo_reset.py


reset_demo_data.py supports:

- Locate the specified demo order
- Check the current order status
- Verify if restoration is needed
- Execute the restoration operation through --apply
- Prevent accidental modification of orders in an unexpected state

test_demo_reset.py verifies:

- The initial state is processing
- After UPDATE, the state becomes shipped
- After automatic restoration, the state reverts to processing

Actual test results:


Automated Reset Test = PASS

7.7 Integration with the Backend

The database has undergone the first round of integration testing with the FastAPI backend written by Member B.

The test results show:

- The backend can connect to the local MariaDB.
- The query of the order list can read real data.
- The queries for order details and customer order history can return normally.
- Several statistical interfaces such as product categories can be executed successfully.

Some APIs still have issues with route order, date parameters, and statistical口径.
These problems have been sorted out and reported to the backend development team. 

Therefore， the database connection and basic reading functions have been verified， but the complete system integration still needs to be tested after being fixed in the backend.


---


## 8. Entity Relationship Description (Relationship Specifications)

### 8.1 Customer and Order

Relationship: Place

Cardinality: 1:N

Each Order must belong to a Customer.

The same Customer can correspond to multiple Orders.

Foreign Key:


orders.customer_id → customers.customer_id


### 8.2 Order and Order Item

Relationship: Contains

Cardinality: 1:N

Each Order Item must belong to an Order.

An Order can contain multiple Order Items. 

Foreign Key:


order_items.order_id → orders.order_id

### 8.3 Order Item and Product

Relationship: Refers to

Cardinality: N:1

Each Order Item must reference a Product.

One Product can appear in multiple order details. 

Foreign Key:


order_items.product_id → products.product_id


### 8.4 Order Item and Seller

Relationship: Sold by

Cardinality: N:1

Each Order Item must be associated with one Seller.

One Seller can sell products in multiple orders. 

Foreign Key:


order_items.seller_id → sellers.seller_id


### 8.5 Order and Payment

Relationship: Has Payment

Cardinality: 1:N

Each Payment must correspond to one Order.

One Order can contain multiple Payments. 

Foreign Key:


payments.order_id → orders.order_id


### 8.6 Order and Review

Relationship: Has Review

Cardinality: 1:N

Each Review must correspond to one Order.

An Order can be associated with multiple Review records,
but it may also have no Review. 

Foreign Key:


reviews.order_id → orders.order_id

### 8.7 Product and Product Category

Relationship: Belongs to

Cardinality: N:1

A Product can belong to at most one Product Category.

A Product Category can correspond to multiple Products.

Product adopts Partial Participation for this relationship.

Due to the presence of missing and mismatched categories in the original data,
this relationship is not enforced through foreign key constraints in the physical database.


---


## 9. Index Design and Performance Evaluation
(Index Design and Performance Evaluation)


### 9.1 Index Design Goals

To enhance the efficiency of order filtering and sorting,
this project establishes a composite index based on order status and purchase time.

The target business scenario is the common query in Q01 Order List:

- Filter by order status
- Filter by purchase date range
- Sort by purchase time in descending order
- Return order records in pagination

### 9.2 Existing Index Check

Using information_schema.STATISTICS,
check the current indexes in the database.

The findings are as follows:

- The main tables all have primary key indexes.
- Some foreign key fields have corresponding indexes.
- orders.order_status and
orders.order_purchase_timestamp
There is currently no composite index applicable to the target filtering query. 

Therefore, a new index has been designed for the order filtering query.

9.3 Composite Index Design

New Index:


idx_orders_status_date


Definition:


CREATE INDEX idx_orders_status_date
ON orders (
order_status,
order_purchase_timestamp
);


The reason for the order of index fields:


1. order_status is used for equality filtering.
2. order_purchase_timestamp is used for date range filtering.
3. The purchase time field is also used for ORDER BY sorting.


Composite indexes can simultaneously support the above query conditions.


### 9.4 Test Query


The test uses the following SQL:


SELECT
order_id,
order_status,
order_purchase_timestamp
FROM orders
WHERE order_status = 'delivered'
AND order_purchase_timestamp >= '2018-01-01'
AND order_purchase_timestamp < '2018-07-01'
ORDER BY order_purchase_timestamp DESC
LIMIT 20;


### 9.5 EXPLAIN Execution Plan Comparison

Before and after creating the index,
use EXPLAIN to analyze the above query separately.


| Metric | Before Index | After Index |
|---|---|---|
| Access Type | ALL | range |
| Possible Keys | NULL | idx_orders_status_date |
| Selected Key | NULL | idx_orders_status_date |
| Estimated Rows | 95,140 | 47,570 |
| Extra | Using where; Using filesort | Using where; Using index |


The results show that:


- The query method was changed from ALL to range.
- The new composite index was actually used.
- The optimizer estimated the number of records to be checked decreased by approximately 50%.
- The execution plan no longer shows "Using filesort".

Here, the "rows" in EXPLAIN is the optimizer's estimated value,
which is not equal to the actual number of records read during execution.

### 9.6 Performance Testing Method

To compare the actual query execution time,
repeated benchmark tests were conducted using Python, PyMySQL, and time.perf_counter(). 

Comparison scheme:


**With Index**


Execute the target SQL normally to enable the database to use the newly added index.


**Without Index**


Exclude the addition of new indexes through the following grammar:


IGNORE INDEX (idx_orders_status_date)


Test Design:

- Warm-up: 5 times
- Repeated Runs: 20 times
- Alternate execution of two queries
- Query conditions remain the same
- Consistency check of returned results

Test Script:


benchmark_indexes.py

9.7 Performance Test Results


| Metric | With Index | Without Index |
|---|---:|---:|
| Mean Latency | 0.4754 ms | 28.2123 ms |
| Median Latency | 0.4698 ms | 28.1139 ms |
| Repeated Runs | 20 | 20 |
| Returned Rows | 20 | 20 |
| Result Consistency | PASS | PASS |


Based on the median calculation:


Median Speedup
= 28.1139 / 0.4698
≈ 59.85×

Median time reduction ratio:


Latency Reduction
= (28.1139 - 0.4698) / 28.1139 × 100%
≈ 98.33%

### 9.8 Discussion of Results

Under the current local testing environment and target query conditions, the newly added composite index significantly improved the execution plan and query performance.

After using the index:

- The database performed index range scanning.
- No additional filesort was required.
- The median query time decreased significantly.
- The 20 returned records were consistent with those without using the index.

However, it should be noted:

1. The 59.85-fold acceleration comes from the specific test query specified here.
2. The results do not represent that all queries can achieve the same improvement.
3. The timing includes the execution and result acquisition overhead of the PyMySQL client.
4. The index increases the storage and update maintenance costs of the database.
5. The benefits of the new index depend on the query filtering conditions and data distribution.

Therefore, this project prioritizes retaining the verified effective indexes rather than creating indexes for all fields.

### 9.9 Index Deployment

To ensure that other team members can reproduce the database structure, the definition of the newly added index is saved in:


database/indexes.sql


This file is used to create the composite indexes required for order query after the database structure is created and data is imported.


---

## 10. Team Handoff Notes


### 10.1 Core Database Files


Member A provides the following files:


- database/schema.sql
- database/import_data.py
- database/validate_data.py
- database/reset_demo_data.py
- database/test_demo_reset.py
- database/benchmark_indexes.py
- database/indexes.sql
- ER Diagram
- Database Design Documentation


10.2 Provide to Member B

Member B is responsible for the Backend API.

Required to use:

- Database Name: olist_db
- 8 core database tables
- Primary Keys
- Foreign Keys
- Field names and data types
- Database connection parameters
- Database queries and transaction mechanisms

Currently, FastAPI is capable of connecting to the database and executing various real queries.

Further work is still required:

- Fixing some exception APIs
- Order status update interface
- Backend regression testing

### 10.3 To Member C

Member C is responsible for the front-end page and demonstration video.

Member A provides:

- Real order data for demonstration
- Test records of order status modifications
- Demonstration data recovery script
- Explanation of database fields and relationships

After the demonstration, the following can be used:


python database/reset_demo_data.py --apply


Restore the original state of the specified demonstration order.

### 10.4 Provide to Member D

Member D is responsible for SQL Analytics, performance testing, and integration of reports.

Key explanations include:

- JOIN relationships between core tables
- Sales amount corresponds to order_items.price
- Freight corresponds to order_items.freight_value
- Payment amount corresponds to payments.payment_value
- Order status and delivery date are from orders
- Review records are from reviews

When conducting statistical analysis, it should be noted that:

- One-to-many JOIN may result in duplicate counting.
- AVG(oi.price) is not equal to Average Order Value.
- Low ratings do not necessarily indicate actual returns.
- Sales amount and payment amount are different business metrics.


**Day 1 — Database Design**


Completed: 

- Dataset field verification
- Primary key candidate validation
- ER Diagram
Database Design Document


**Day 2 — Database Implementation**


Completed:


- schema.sql
- Database and data table creation
- Import of 550,759 pieces of data
- Foreign key constraints and data integrity verification


**Day 3 — Transaction Testing**


Completed:

- UPDATE test
- COMMIT test
- ROLLBACK test
- Demonstration of order restoration script
- Automatic restoration test


**Day 4 — Index Optimization**


Completed:

- Check of existing indexes in the database
- Addition of composite indexes
- Comparison of EXPLAIN execution plans
- 20 repeated performance tests
- Verification of ER Diagram
- Update of database design documentation


**Day 5 — Integration and Validation**


Subsequent tasks:

- Assist Member D in verifying the business SQL queries
- Cooperate with Member B to conduct API regression tests
- Verify the integration between the database and the front-end business processes


**Day 6 — Final Preparation**


Subsequent tasks:

- Review the database code and operation instructions
- Assist with system demonstrations and video recording
- Ensure that the demonstration data can be correctly restored


**Day 7 — Final Submission**


Subsequent tasks:

- Final database verification
- Check the completeness of submitted files
- Cooperate with the team to complete the final submission


---


## 11. Conclusion

This project completed the design, implementation, integrity verification, transaction testing, and index optimization of the relational database based on Olist e-commerce data.

The database consists of 8 core tables with a total of 550,759 records, and maintains the main reference relationships through 6 foreign key constraints.

The database implementation can support the storage and association query of core business data such as orders, customers, products, payments, and evaluations.

Transaction testing verified the processes of order status modification, COMMIT, ROLLBACK, and demonstration data recovery.

In the scenario of filtering by order status and purchase time, a new composite index improved the query execution plan, and achieved a median query acceleration of approximately 59.85 times in 20 local benchmark tests.

The core work of the database layer has been completed at present. Subsequently, it will continue to cooperate with the backend, frontend, and business analysis module to complete the overall system integration and final delivery.