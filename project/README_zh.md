
# Olist Database Configuration and Usage Instructions

## 1. Project Overview

This directory contains the database-related files for the DSC5003 Olist e-commerce project, including database table structures, data import programs, data validation scripts, and ER Diagrams.

Database Name: olist_db

Tested Operating Environments:

- MariaDB 10.4.28
- Python 3.14
- PyMySQL
- pandas (for data checking)
- XAMPP 8.2.4 (for macOS)

This project is designed with a relational database and consists of 8 core data tables.

The system mainly supports:

- Management of customer and seller information
- Query of orders and order details
- Query of products and product categories
- Query of payment records and customer evaluations
- Analysis of sales and order fulfillment

## 2. Database Tables

The database consists of the following 8 core tables:

| Table Name | Corresponding Entity | Expected Record Count |
|---|---|---:|
| customers | Customer (Client) | 99,441 |
| orders | Order (Transaction) | 99,441 |
| order_items | Order Item (Detail) | 112,650 |
| products | Product (Good) | 32,951 |
| sellers | Seller (Vendor) | 3,095 |
| payments | Payment (Transaction) | 103,886 |
| reviews | Review (Comment) | 99,224 |
| product_categories | Product Category (Classification) | 71 |

Total records: 550,759

The above data are all from the Olist Brazilian E-Commerce Dataset.

The original CSV file is saved at:


data/raw/

## 3. Database Installation and Configuration (Setup)


### Step 1: Install Python Dependencies


Open the PyCharm Terminal.


Make sure the terminal is already in the virtual environment of the project (.venv).


Execute the following command in the project root directory:


```bash
python -m pip install pymysql pandas
```


Among them:


- PyMySQL: Used for connecting to MariaDB/MySQL in Python.
- pandas: Used for checking the raw CSV data.

### Step 2: Start MariaDB/MySQL


This project uses MariaDB provided by XAMPP.

On Mac:

1. Open XAMPP Manager.
2. Go to Manage Servers.
3. Start the MySQL Database.
4. If you want to use phpMyAdmin, also start the Apache Web Server.

Then open the browser and visit:


http://localhost/phpmyadmin


The tested database environment for this project is:

MariaDB 10.4.28

Other team members can also use compatible MySQL or MariaDB environments,
but they need to check SQL compatibility based on their own database versions. 

### Step 3: Create Database and Data Tables

Open:


database/schema.sql


This file contains:

- Creating the olist_db database
- Creating 8 core data tables
- Setting Primary Key
- Setting Composite Primary Key
- Setting Foreign Key
- Setting data types and NULL constraints for fields

Execute schema.sql using phpMyAdmin or other SQL clients.

After execution, the database should contain:


- customers
- orders
- order_items
- products
- sellers
- payments
- reviews
- product_categories


Note:


The database table needs to be created before importing the CSV file.

### Step 4: Configure Database Connection


The database import and verification program supports the following environment variables:


| Environment Variable | Function |
|---|---|
| OLIST_DB_USER | Database Username |
| OLIST_DB_PASSWORD | Database Password |
| OLIST_DB_NAME | Database Name |
| OLIST_DB_SOCKET | Local Socket Path |
| OLIST_DB_HOST | Database Server Address |
| OLIST_DB_PORT | Database Port |

Test environment on this machine is as follows:

Database Name: olist_db

Username: root

Port: 3306

Socket Path:


/Applications/XAMPP/xamppfiles/var/mysql/mysql.sock


Note:


The above Socket path is only applicable to the current Mac XAMPP installation environment.

If team members are using Windows, Linux or other database configurations, they need to modify the corresponding connection parameters.

Do not submit the actual database password to GitHub.

### Step 5: Import CSV Data


Make sure the original CSV file is located at:


data/raw/


Execute in the project root directory:


```bash
python database/import_data.py
```


The unified import script will process the data in the order of foreign key dependencies:


1. customers
2. product_categories
3. products
4. sellers
5. orders
6. order_items
7. payments
8. reviews


The reason for adopting this sequence is that the Foreign Key in the sub-table must refer to the existing records in the parent table.


For example:


orders.customer_id → customers.customer_id


Therefore, Customers must be imported first, followed by Orders.

The import process will also automatically handle the following:

- Missing values in CSV
- Leading zeros in postal codes
- Integer types
- DECIMAL amount fields
- Date fields
- Batch insertion
- Transaction commit and rollback

If a table already contains the expected number of records,
the program will display "SKIPPED" to avoid duplicate imports.

If there are non-zero but unexpected record counts in the table,
the program will stop instead of directly overwriting the existing data.


Note:


"SKIPPED" merely indicates that the current record count meets the expected value,
but it does not mean that each piece of data content has been verified individually.

### Step 6: Validate the Database


Execute the following command in the project root directory:


```bash
python database/validate_data.py
```


The verification procedure consists of three main parts.

#### 6.1 Check of Record Counts in Data Tables

Verify whether the actual record counts of all 8 tables match the expected values.

#### 6.2 Foreign Key Verification

Verify the following 6 sets of foreign key relationships:


1. orders.customer_id → customers.customer_id
2. order_items.order_id → orders.order_id
3. order_items.product_id → products.product_id
4. order_items.seller_id → sellers.seller_id
5. payments.order_id → orders.order_id
6. reviews.order_id → orders.order_id


The inspection contents include:


- Whether the foreign key constraints actually exist
- Whether there are orphaned records (Orphan Rows)


#### 6.3 Data Quality Inspection for Product Category


Inspection:


- The number of records where the product category is NULL
- The number of records where the product category cannot be matched with the translation table


After the verification is successful, the program will output:

```text
=== FINAL RESULT ===
All database validation checks passed!
```

## 4. Data Quality Notes

### 4.1 Problem of Missing Product Categories

In the Products table, there are:

- 610 records where product_category_name is NULL
- 13 records of non-empty categories that do not match the Product Categories

To preserve the original product data,
this project did not enforce the setting of a Foreign Key for this association. 

Therefore:


products.product_category_name


With:


product_categories.product_category_name


Currently, it is a logical association relationship.

When conducting a query for product categories, it is recommended to use LEFT JOIN,
to avoid losing product data due to the lack of translation records.

### 4.2 Geolocation Data

The original Geolocation dataset contains:

- Total record count: 1,000,163
- Completely duplicate records: 261,831

Since geolocation_zip_code_prefix is not unique,
it cannot be directly used as the Primary Key.

The current project mainly focuses on order management and performance analysis,
and does not require the use of latitude and longitude to calculate delivery distances for the time being.

Therefore, Geolocation is not included in the initial core database,
but is still retained in data/raw for subsequent expansion use.

### 4.3 Order and Payment Records

The Orders table contains 99,441 order records.

The Payments table has 103,886 payment records, covering 99,440 different orders.

Therefore, there is 1 order that does not have a corresponding payment record.

This does not violate the current foreign key constraints, as each Payment must reference a valid Order, but not every Order must have a Payment.

### 4.4 Order and Review Records

The Reviews table has 99,224 records, involving 98,673 different orders.

Some orders do not have review records, while some orders may have multiple review records.

Therefore, when conducting order evaluation statistics, attention should be paid to the potential duplicate counting issue caused by one-to-many JOIN.

## 5. Important Notes

- All original CSV files remain unchanged.
- During the import process, Foreign Key checks are not disabled.
- Do not randomly delete parent table records that are referenced by child tables.
- Use Transaction Rollback when the import fails.
- When modifying order status, use recoverable demo data.
- Do not directly make irreversible modifications to the official historical data.
- Do not upload database passwords to public code repositories. 

The current unified import script has passed the test of skipping logic for existing data. 

It is still recommended to perform a complete import test in a brand-new empty database in the future, to verify the end-to-end process from schema.sql to import_data.py.

## 6. Main Files Description


| File | Purpose |
|---|---|
| schema.sql | Create the database and all 8 tables |
| import_data.py | Unified CSV data import |
| validate_data.py | Automated database validation |
| profile_olist.py | Statistical and inspection of raw data |
| check_keys.py | Primary Key check |
| check_foreign_keys.py | Foreign Key check |
| database_design.md | English description of database design |
| database_design_zh.md | Chinese description of database design |
| olist_er_diagram.drawio | Editable ER Diagram |
| olist_er_diagram.drawio.pdf | ER Diagram PDF |


## 7. Current Project Progress (Completion Status)


### Day 1: Database Design


Completed:


- Initial CSV data check
- Primary Key verification
- Foreign Key verification
- ER Diagram drawing
- Database design description


### Day 2: Database Implementation


Completed:


- Creating olist_db
- Creating 8 core tables
- Establishing 6 Foreign Keys
- Importing 550,759 records
- Verifying the total record count
- Automated integrity check
- Integrating unified data import script


Pending Completion:


- End-to-end import test of a brand-new empty database
- Project handover and final file organization


## 8. Team Handoff Explanation


### Member A: Database Design & Import


Responsibilities:


- Database design
- ER Diagram
- Schema
- CSV import
- Data integrity verification
- Database initialization instructions

### Member B: Backend Development

Development can be based on the database schema: 

- Order query interface
- Customer information interface
- Product and seller information interface
- Order status update interface

### Member D: SQL Analytics

The analysis can be conducted based on the existing data tables as follows:

- Sales trend analysis
- Seller performance analysis
- Delivery fulfillment analysis
- Sales analysis by product category

All members should uniformly use the database table names and the original field names,
to avoid naming conflicts between SQL, Backend and Frontend.
