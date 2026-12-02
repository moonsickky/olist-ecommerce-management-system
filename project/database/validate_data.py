import os
import pymysql

# Database connection
db_config = {
    "user": os.getenv("OLIST_DB_USER", "root"),
    "password": os.getenv("OLIST_DB_PASSWORD", ""),
    "database": os.getenv("OLIST_DB_NAME", "olist_db"),
    "charset": "utf8mb4",
}

socket_path = os.getenv("OLIST_DB_SOCKET")
if socket_path:
    db_config["unix_socket"] = socket_path
else:
    db_config["host"] = os.getenv("OLIST_DB_HOST", "127.0.0.1")
    db_config["port"] = int(os.getenv("OLIST_DB_PORT", "3306"))

connection = pymysql.connect(**db_config)

EXPECTED_COUNTS = {
    "customers": 99441,
    "orders": 99441,
    "order_items": 112650,
    "products": 32951,
    "sellers": 3095,
    "payments": 103886,
    "reviews": 99224,
    "product_categories": 71
}

FOREIGN_KEYS = [
    ("orders", "customer_id", "customers", "customer_id"),
    ("order_items", "order_id", "orders", "order_id"),
    ("order_items", "product_id", "products", "product_id"),
    ("order_items", "seller_id", "sellers", "seller_id"),
    ("payments", "order_id", "orders", "order_id"),
    ("reviews", "order_id", "orders", "order_id")
]

all_passed = True

try:
    with connection.cursor() as cursor:

        print("=== TABLE ROW COUNT VALIDATION ===")

        for table, expected in EXPECTED_COUNTS.items():
            cursor.execute(f"SELECT COUNT(*) FROM `{table}`")
            actual = cursor.fetchone()[0]

            passed = actual == expected
            all_passed = all_passed and passed

            status = "PASS" if passed else "FAIL"

            print(
                f"{table}: {actual:,} / {expected:,} "
                f"[{status}]"
            )

        print("\n=== FOREIGN KEY VALIDATION ===")

        cursor.execute("""
            SELECT TABLE_NAME, COLUMN_NAME,
                   REFERENCED_TABLE_NAME,
                   REFERENCED_COLUMN_NAME
            FROM information_schema.KEY_COLUMN_USAGE
            WHERE TABLE_SCHEMA = DATABASE()
              AND REFERENCED_TABLE_NAME IS NOT NULL
        """)

        existing_fks = set(cursor.fetchall())

        for child, child_key, parent, parent_key in FOREIGN_KEYS:

            fk = (child, child_key, parent, parent_key)
            constraint_exists = fk in existing_fks

            query = f"""
                SELECT COUNT(*)
                FROM `{child}` AS c
                LEFT JOIN `{parent}` AS p
                  ON c.`{child_key}` = p.`{parent_key}`
                WHERE c.`{child_key}` IS NOT NULL
                  AND p.`{parent_key}` IS NULL
            """

            cursor.execute(query)
            orphan_count = cursor.fetchone()[0]

            passed = constraint_exists and orphan_count == 0
            all_passed = all_passed and passed

            status = "PASS" if passed else "FAIL"

            print(
                f"{child}.{child_key} -> "
                f"{parent}.{parent_key}: "
                f"constraint={constraint_exists}, "
                f"orphans={orphan_count} [{status}]"
            )

        print("\n=== PRODUCT CATEGORY DATA QUALITY ===")

        cursor.execute("""
            SELECT
                SUM(p.product_category_name IS NULL),
                SUM(
                    p.product_category_name IS NOT NULL
                    AND pc.product_category_name IS NULL
                )
            FROM products AS p
            LEFT JOIN product_categories AS pc
              ON p.product_category_name =
                 pc.product_category_name
        """)

        null_count, unmatched_count = cursor.fetchone()

        print("NULL categories:", null_count)
        print("Unmatched categories:", unmatched_count)

        passed = null_count == 610 and unmatched_count == 13
        all_passed = all_passed and passed

        print("Category quality check:",
              "PASS" if passed else "FAIL")

        print("\n=== FINAL RESULT ===")

        if all_passed:
            print("All database validation checks passed!")
        else:
            print("Some validation checks failed!")
            raise SystemExit(1)

finally:
    connection.close()
