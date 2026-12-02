# Olist Integration Project Operation Instructions

This directory is the operational version after integration, which has incorporated the React front-end and completed the necessary FastAPI query interfaces for the six business pages. The original CSV files will not be modified by the front-end; only the order status demonstration will be written to the local database copy. 

## Directory Structure


```text
project/
├─ database/                 FastAPI, import and validation scripts
├─ data/raw/                 9 original Olist CSV files
├─ frontend/                 React + Vite + Ant Design front-end
├─ olist_sql_queries/        Core/extended queries and query tests for team members
├─ indexes.sql               Composite index for order status and date
├─ olist_queries.sql         Q01/Q03/Q04/Q05/Q06/Q09/Q11
├─ query_README_zh.md        SQL Query Access Instructions
├─ schema.sql                8 Core Tables
└─ README_zh.md              Original Database Description
```

## Backend Modification Scope

The three initial fixes as agreed upon have been completed:

1. Added `PATCH /api/orders/{order_id}/status`, performing validated order status modifications on the database replica.
2. Registered the dynamic order details route after the static Analytics route to prevent `delivery-analysis` and `monthly-trends` from being used as order IDs.
3. Fixed the SQL for the delivery analysis when no date parameter is provided, and supplemented the delay quantity, average fulfillment days, and average delay days.

The differences in parameter names and return structures were adapted in `frontend/src/services/api.js`, while the original list and detail formats on the backend remained unchanged.

To enable the four new pages to read real data, three read-only list interfaces were added, and the product category interface was enhanced:

- `GET /api/customers`: Customer filtering, pagination, and historical order summaries.
- `GET /api/products`: Product filtering, pagination, category translation, sales volume and sales amount.
- `GET /api/sellers`: Seller filtering, pagination, order count, sales amount, and average rating.
- `GET /api/products/categories`: Returns both Portuguese categories and English translations.

These interfaces only read the database and do not modify the original SQL files or the raw CSV by the team members.

The latest group results in `project(5).zip` have also been merged:

- `GET /api/analytics/fulfillment/summary`: Summarizes fulfillment performance by overall or state.
- `GET /api/analytics/fulfillment/exceptions`: Returns paginated delayed or undelivered orders.
- `GET /api/analytics/sales/summary`: Summarizes sales and shipping costs by day, week, month, or overall.
- `GET /api/analytics/sellers/performance`: Calculates seller rankings by sales amount or order quantity.
- `GET /api/products/low-rating-rate`: Counts the rate of low ratings for delivered orders.
- The average order value for customer lifetime value interfaces was changed to "Product sales ÷ De-duplicated order count".

The original `/api/products/return-rate` was temporarily retained to be compatible with old calls; the new code should use the more semantically accurate `low-rating-rate`.

## Start Backend

### Windows One-Click Startup

Double-click the `START_PROJECT.cmd` file in the root directory of the project. The script will sequentially check and start the local MySQL, FastAPI, and React services, and then open the browser. The database password is read from the file `D:\codex\olist-mysql-local\LOCAL_CREDENTIALS.txt` outside the project directory and will not be written to the submitted file.

You can also execute it in PowerShell without automatically opening the browser:


```powershell
cd D:\codex\project
.\START_PROJECT.ps1 -NoBrowser
```


Start separately


Execute in the project root directory:


```bash
python -m pip install -r database/requirements.txt
python -m uvicorn database.app:app --reload --host 127.0.0.1 --port 800
```


Open the interface documentation:


```text
http://127.0.0.1:8000/docs
```


The backend connects to MariaDB/MySQL through the following environment variables:


```text
OLIST_DB_HOST = 127.0.0.1
OLIST_DB_PORT=3306
OLIST_DB_USER = Your database user
OLIST_DB_PASSWORD = Your database password
OLIST_DB_NAME=olist_db
```


Windows, macOS and other member computers all use their own local database accounts. Do not submit the account passwords to the project archive or Git repository.

## Start the Frontend


Open a new terminal:


```bash
cd frontend
pnpm install
pnpm dev
```


Browser access:


```text
http://localhost:5173
```


The development environment uses the real FastAPI by default. Vite will forward the `/api` to `http://127.0.0.1:8000`, so there is no need to modify the backend CORS. 

If the backend is on another computer, copy `frontend/.env.example` to `frontend/.env.local` and modify:


```text
VITE_DEV_API_TARGET = http://IP address of the backend computer:800
```


## Front-end Adaptation Content

- `page_size` is converted to `per_page` on the backend.
- `order_status` is converted to `status`.
- `date_from/date_to` is converted to `start_date/end_date`.
- `data/per_page` on the backend is converted to `items/page_size` on the front-end.
- The `order/items/payments/reviews` of the order details are organized into a unified structure for the front-end.
- The complete 32-bit order ID directly calls the details interface.
- The Dashboard combines the total number of orders, monthly trends, and delivery analysis into three real interfaces.
- After the order status is successfully modified, the real details and list are re-read.
- Customers, Products, and Sellers use real pagination query interfaces.
- Analytics combines the monthly sales, delivery, evaluation, payment, seller, and geographical analysis interfaces in parallel.
- The latest group Analytics interface supports unified date intervals, regions, granularity, and ranking parameters, and can be debugged directly in `/docs`.

## Test and Demonstration Data Restoration

The member update package has provided `database/reset_demo_data.py`. The script defaults to performing a dry run and does not modify the data:


```bash
python database/reset_demo_data.py
```


After confirming that the status of the demonstration order meets the expectations, use the following command to restore the demonstration order to its original state:


```bash
python database/reset_demo_data.py --apply
```


This script supports the environment variables `OLIST_DB_HOST`, `OLIST_DB_PORT`, `OLIST_DB_USER`, `OLIST_DB_PASSWORD` and `OLIST_DB_NAME`. The `--apply` option will modify the database replica. Before running, it is necessary to confirm that the connection is to the project database. 

## Demonstration Sequence

1. Start MariaDB, FastAPI and React.
2. The Dashboard displays the total number of real orders, monthly sales trends and fulfillment indicators.
3. The Orders page filters real orders.
4. Open the details to display the product, payment and evaluation.
5. Use the specified demonstration order to modify the status.
6. Show the real data of Customers, Products, Sellers and Analytics one by one.
7. After the demonstration, run the reset script provided by the team to restore the data.
