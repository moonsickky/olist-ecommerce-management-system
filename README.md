# olist-ecommerce-management-system
Olist-based e-commerce order and fulfillment management system

## 1. Project Overview
This project is a web-based application for managing and analysing historical e-commerce operations data. It uses the Brazilian E-Commerce Public Dataset by Olist, which contains approximately 99,000 orders placed between 2016 and 2018, together with related customer, product, seller, payment, review, and delivery records.
The application stores the data in MariaDB and connects a FastAPI back end to a React front end. It provides six pages: Overview, Orders, Customers, Products, Sellers, and Analytics. Users can filter and review orders, view order details, update the status of a demonstration order, browse customer, product, and seller records, and view sales, delivery, seller, review, and payment summaries.
The system works with historical data rather than live Olist transactions. A reset script is provided to restore the demonstration order status after testing.


## 2. Project Structure
The repository-level README is in the outer folder, and the original project files remain in the `project/` subfolder. The tree below shows both levels. Generated files and installed dependencies are omitted.

**Before running the setup, startup, or test commands below, open a terminal in the `project/` subfolder.** Unless a path is explicitly prefixed with `project/`, command paths below are relative to that subfolder.

```text
olist-ecommerce-management-system/
├── README.md                      Repository overview and setup guide
└── project/                       Original project directory
    ├── README.md
    ├── data/
    │   └── raw/                         Original Olist CSV files
    ├── database/
    │   ├── app.py                       FastAPI back-end application
    │   ├── import_data.py               Data import script
    │   ├── validate_data.py             Data validation script
    │   ├── reset_demo_data.py           Demo order status reset script
    │   ├── test_connection.py           Database connection test
    │   ├── test_demo_reset.py           Demo data reset test
    │   └── requirements.txt             Python dependencies
    ├── frontend/
    │   ├── src/
    │   │   ├── components/              Front-end pages and components
    │   │   ├── services/api.js           API calls to the back end
    │   │   ├── App.jsx                  Application navigation and layout
    │   │   └── main.jsx                 Front-end entry point
    │   ├── public/                      Static assets
    │   ├── package.json                Front-end dependencies and scripts
    │   ├── pnpm-lock.yaml              Locked front-end dependency versions
    │   ├── vite.config.js               Vite configuration
    │   └── .env.example                 Example front-end environment settings
    ├── olist_sql_queries/
    │   ├── olist_queries/               Core and extended SQL queries
    │   ├── test_queries/                SQL test scripts and results
    │   ├── evaluation_method_revised.md Index evaluation method
    │   └── readme.md                    SQL execution instructions
    ├── schema.sql                       Database schema
    ├── indexes.sql                      Composite index for order queries
    ├── olist_queries.sql                SQL query script
    ├── RUN_PROJECT_zh.md                Integrated project run guide
    ├── query_README_zh.md               SQL query guide
    ├── database_design_zh.md            Database design notes
    ├── olist_er_diagram.drawio.pdf      ER diagram
    ├── START_PROJECT.cmd                Windows startup script
    └── START_PROJECT.ps1                PowerShell startup script
```


## 3. Technology Stack 
- **Database:** MariaDB 10.4.28.
- **Backend:** Python, FastAPI, Pydantic, PyMySQL, and Uvicorn. PyMySQL is used to connect to the database.
- **Frontend:** React 19, Vite, Ant Design, `@ant-design/icons`, Axios, ECharts, `echarts-for-react`, and Day.js.


## 4. Prerequisites
Install and prepare the following software and tools before running the system:

- **MariaDB:** The project documentation records version 10.4.28 as the tested version. A compatible MySQL or MariaDB environment can also be used.
- **Python:** The project documentation records version 3.14 as the tested version.
- **Node.js:** Required to run the frontend development tools. The current project files do not specify a required version.
- **pnpm:** Used to install frontend dependencies and start the frontend development server.
- **Database:** Ensure that the MariaDB/MySQL service is running and that the project database has been created and populated before starting the system.


## 5. Database Setup
The Olist CSV files are under `project/data/raw/` in the repository; they do not need to be downloaded again. Follow these steps to set up and import the database:

- **Create the database:** Start the MariaDB/MySQL service and run the following 
   ```sql
   CREATE DATABASE IF NOT EXISTS olist_db
   CHARACTER SET utf8mb4
   COLLATE utf8mb4_unicode_ci;
   ```
- **Create the tables:** Run `project/schema.sql` using a database client. It selects olist_db and creates the eight core tables.
- **Configure the database connection:** Set OLIST_DB_HOST, OLIST_DB_PORT, OLIST_DB_USER, OLIST_DB_PASSWORD, and OLIST_DB_NAME according to the local database configuration. The default database name is olist_db, and the default host and port are 127.0.0.1:3306.
- **Import the data:** From the project root, run:
   ```bash
   python database/import_data.py
   ```
The import script reads the CSV files from data/raw/ and imports eight of them in foreign-key dependency order. The archive also includes olist_geolocation_dataset.csv, but the current script does not import it into the database.

## 6. Configuration
### Database Connection
The backend connects to MariaDB/MySQL using environment variables. Set the following values on the local machine and replace the placeholders with the local database settings:
   ```env
   OLIST_DB_HOST=127.0.0.1
   OLIST_DB_PORT=3306
   OLIST_DB_USER=<local_db_user>
   OLIST_DB_PASSWORD=<set_locally>
   OLIST_DB_NAME=olist_db
   ```
For environments using a Unix socket, set `OLIST_DB_SOCKET` to the local socket path. Configure the database password locally. 
### Frontend and Backend API Address
By default, the frontend sends requests to `/api`, and the Vite development server proxies these requests to `http://127.0.0.1:8000`. The local development settings are:
   ```env
   VITE_USE_MOCK_API=false
   VITE_API_BASE_URL=/api
   VITE_DEV_API_TARGET=http://127.0.0.1:8000
   ```
If the backend runs on another computer, change `VITE_DEV_API_TARGET` to that computer's IP address and port, for example, `http://<backend-ip>:8000`. These frontend environment variables can be stored in `project/frontend/.env.local` (relative to the repository folder). Do not include or commit database passwords in this file.


## 7. How to Run
Make sure the project database has been created and populated, then choose one of the following methods to start the system.

### Option 1: One-click startup on Windows with the browser opening automatically
Double-click `project/START_PROJECT.cmd` from the repository folder. The script checks and starts the local MySQL service, FastAPI backend, and React frontend in sequence, then opens the browser.

The one-click script requires database credentials to be configured on the local computer. Do not put a real password in the README or include it in the project archive. On other computers, configure the local database connection as described in [Configuration](#6-configuration).

### Option 2: One-click startup from PowerShell without opening the browser
Run the following commands in PowerShell. Replace the example path with the actual project directory:
   ```powershell
   cd D:\path\to\olist-ecommerce-management-system\project
   .\START_PROJECT.ps1 -NoBrowser
   ```
The script checks and starts the local MySQL service, FastAPI backend, and React frontend in sequence. After startup, open <http://localhost:5173> in a browser.

### Option 3: Start the database, backend, and frontend separately
1. **Start the database.** Start the local MariaDB/MySQL service. Make sure `olist_db` exists, the tables have been created, and the CSV data has been imported.
2. **Start the backend.** Open a terminal in the project root, install the Python dependencies, and start FastAPI:
   ```bash
   python -m pip install -r database/requirements.txt
   python -m uvicorn database.app:app --reload --host 127.0.0.1 --port 8000
   ```
   Backend API documentation: <http://127.0.0.1:8000/docs>
3. **Start the frontend.** Open a separate terminal, enter the `frontend/` directory, and start React:
   ```bash
   cd frontend
   pnpm install
   pnpm dev
   ```
4. **Open the system.** Visit <http://localhost:5173> in a browser.

## 8. Testing and Demo Data
### Database and SQL Query Checks

Start MariaDB/MySQL and make sure the project database has been populated. From the project root, run:

   ```bash
   python database/test_connection.py
   python database/validate_data.py
   ```
`test_connection.py` checks the database connection. `validate_data.py` checks table row counts, foreign-key relationships, and product-category data.

You can also execute `project/olist_sql_queries/test_queries/test_queries.sql` using phpMyAdmin or another MariaDB/MySQL client to inspect the SQL query results. Test notes and expected results are recorded in `project/olist_sql_queries/test_queries/test_results.md`. These checks cover the database and SQL query layer.

### Manual FastAPI Endpoint Testing
After starting the backend, open <http://127.0.0.1:8000/docs> in a browser. Select an endpoint, enter test parameters, and click **Try it out** and **Execute**. Check the HTTP status code and response content.
You can check GET endpoints for orders, customers, products, sellers, and analytics. When testing the PATCH endpoint for changing an order status, use the designated demo order and restore its status with the demo data reset script afterward.

### Manual System Flow Testing in the Browser
After starting the database, backend, and frontend, visit <http://localhost:5173>. Use the pages to check whether the frontend retrieves API data and displays results and details correctly. Suggested workflows include order filtering, viewing order details, changing an order status, and checking the Dashboard, Customers, Products, Sellers, and Analytics pages.
These browser-based checks manually verify the system flow between the frontend, API, and database. The current project files do not include a complete automated full-stack system test suite.
### Reset Demo Data
`database/reset_demo_data.py` restores a designated demo order to its original status. By default, the script performs a dry run and does not change the data:
   ```bash
   python database/reset_demo_data.py
   ```
After confirming that the connection points to the project database, apply the reset with:
   ```bash
   python database/reset_demo_data.py --apply
   ```
The script restores the demo order status from `shipped` to `processing`. If the order is already in its original status, the script makes no changes.
`database/test_demo_reset.py` temporarily changes the designated demo order to `shipped`, runs the reset script, and checks that the order has returned to `processing`:
   ```bash
   python database/test_demo_reset.py
   ```
This script changes and then restores the demo order status. Confirm that the connection points to the project database before running it. Do not run it against an important database or a database unrelated to the project.
