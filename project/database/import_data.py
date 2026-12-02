
import csv
import os
from pathlib import Path
from decimal import Decimal

import pymysql

# =====================================
# 1. Project Configuration
# =====================================

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data" / "raw"

DB_SOCKET = os.getenv("OLIST_DB_SOCKET")

if not DB_SOCKET:
    default_socket = Path(
        "/Applications/XAMPP/xamppfiles/var/mysql/mysql.sock"
    )
    if default_socket.exists():
        DB_SOCKET = str(default_socket)

DB_CONFIG = {
    "user": os.getenv("OLIST_DB_USER", "root"),
    "password": os.getenv("OLIST_DB_PASSWORD", ""),
    "database": os.getenv("OLIST_DB_NAME", "olist_db"),
    "charset": "utf8mb4",
    "autocommit": False
}

if DB_SOCKET:
    DB_CONFIG["unix_socket"] = DB_SOCKET
else:
    DB_CONFIG["host"] = os.getenv("OLIST_DB_HOST", "127.0.0.1")
    DB_CONFIG["port"] = int(os.getenv("OLIST_DB_PORT", "3306"))


# =====================================
# 2. Table Configuration
# =====================================

# Import order respects foreign key dependencies.

TABLES = [
    ("customers", "olist_customers_dataset.csv", 99441),
    ("product_categories", "product_category_name_translation.csv", 71),
    ("products", "olist_products_dataset.csv", 32951),
    ("sellers", "olist_sellers_dataset.csv", 3095),
    ("orders", "olist_orders_dataset.csv", 99441),
    ("order_items", "olist_order_items_dataset.csv", 112650),
    ("payments", "olist_order_payments_dataset.csv", 103886),
    ("reviews", "olist_order_reviews_dataset.csv", 99224)
]

BATCH_SIZE = 1000

INTEGER_COLUMNS = {
    "order_item_id",
    "payment_sequential",
    "payment_installments",
    "review_score",
    "product_name_lenght",
    "product_description_lenght",
    "product_photos_qty"
}

DECIMAL_COLUMNS = {
    "price",
    "freight_value",
    "payment_value",
    "product_weight_g",
    "product_length_cm",
    "product_height_cm",
    "product_width_cm"
}

ZIP_COLUMNS = {
    "customer_zip_code_prefix",
    "seller_zip_code_prefix"
}


# =====================================
# 3. Data Cleaning
# =====================================

def convert_value(column, value):
    if value is None or value.strip() == "":
        return None

    value = value.strip()

    if column in ZIP_COLUMNS:
        return value.zfill(5)

    if column in INTEGER_COLUMNS:
        return int(value)

    if column in DECIMAL_COLUMNS:
        return Decimal(value)

    return value


# =====================================
# 4. Import One Table
# =====================================

def import_table(connection, table_name, filename, expected_rows):
    csv_path = DATA_DIR / filename

    if not csv_path.exists():
        raise FileNotFoundError(csv_path)

    print(f"\n=== Importing {table_name} ===")

    with connection.cursor() as cursor:
        cursor.execute(f"SELECT COUNT(*) FROM `{table_name}`")
        existing_rows = cursor.fetchone()[0]

        if existing_rows == expected_rows:
            print(
                f"SKIPPED: {table_name} already contains "
                f"{existing_rows:,} rows."
            )
            return

        if existing_rows != 0:
            raise RuntimeError(
                f"{table_name} contains {existing_rows:,} rows, "
                f"expected either 0 or {expected_rows:,}. "
                "Import stopped to prevent duplicates."
            )

        with open(csv_path, encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            columns = reader.fieldnames

            if not columns:
                raise ValueError(f"No CSV header found: {filename}")

            # Check CSV columns against actual database columns.
            cursor.execute(f"SHOW COLUMNS FROM `{table_name}`")
            db_columns = [row[0] for row in cursor.fetchall()]

            if columns != db_columns:
                raise ValueError(
                    f"Column mismatch in {table_name}\n"
                    f"CSV: {columns}\n"
                    f"Database: {db_columns}"
                )

            column_sql = ", ".join(f"`{col}`" for col in columns)
            placeholders = ", ".join(["%s"] * len(columns))

            insert_sql = (
                f"INSERT INTO `{table_name}` ({column_sql}) "
                f"VALUES ({placeholders})"
            )

            batch = []
            total = 0

            for row in reader:
                values = tuple(
                    convert_value(col, row[col])
                    for col in columns
                )

                batch.append(values)

                if len(batch) >= BATCH_SIZE:
                    cursor.executemany(insert_sql, batch)
                    total += len(batch)
                    batch.clear()

                    print(f"Processed {total:,} rows")

            if batch:
                cursor.executemany(insert_sql, batch)
                total += len(batch)

        if total != expected_rows:
            raise ValueError(
                f"{table_name}: expected {expected_rows:,} rows, "
                f"but CSV contained {total:,}."
            )

        cursor.execute(f"SELECT COUNT(*) FROM `{table_name}`")
        actual_rows = cursor.fetchone()[0]

        if actual_rows != expected_rows:
            raise ValueError(
                f"Database row count mismatch for {table_name}: "
                f"{actual_rows:,} vs {expected_rows:,}"
            )

    connection.commit()

    print(f"SUCCESS: {table_name} - {actual_rows:,} rows")


# =====================================
# 5. Main Import Process
# =====================================

def main():
    print("Olist Database Import")
    print("=====================")
    print(f"Data directory: {DATA_DIR}")

    connection = pymysql.connect(**DB_CONFIG)

    try:
        for table_name, filename, expected_rows in TABLES:
            try:
                import_table(
                    connection,
                    table_name,
                    filename,
                    expected_rows
                )
            except Exception:
                connection.rollback()
                print(f"FAILED: {table_name}. Transaction rolled back.")
                raise

        print("\n====================================")
        print("All 8 tables processed successfully!")
        print("====================================")

    finally:
        connection.close()


if __name__ == "__main__":
    main()
