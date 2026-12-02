
import argparse
import os
from pathlib import Path

import pymysql

# Demo order used in Day 3 transaction tests
ORDER_PREFIX = "d3c8851a"
ORIGINAL_STATUS = "processing"
DEMO_STATUS = "shipped"


def get_connection():
    socket_path = os.getenv(
        "OLIST_DB_SOCKET",
        "/Applications/XAMPP/xamppfiles/var/mysql/mysql.sock"
    )

    config = {
        "user": os.getenv("OLIST_DB_USER", "root"),
        "password": os.getenv("OLIST_DB_PASSWORD", ""),
        "database": os.getenv("OLIST_DB_NAME", "olist_db"),
        "charset": "utf8mb4",
        "autocommit": False
    }

    if Path(socket_path).exists():
        config["unix_socket"] = socket_path
    else:
        config["host"] = os.getenv("OLIST_DB_HOST", "127.0.0.1")
        config["port"] = int(os.getenv("OLIST_DB_PORT", "3306"))

    return pymysql.connect(**config)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Actually restore the demo order"
    )
    args = parser.parse_args()

    connection = get_connection()

    try:
        with connection.cursor() as cursor:
            connection.begin()

            # Locate exactly one demo order
            cursor.execute(
                """
                SELECT order_id, order_status
                FROM orders
                WHERE order_id LIKE %s
                FOR UPDATE
                """,
                (ORDER_PREFIX + "%",)
            )

            rows = cursor.fetchall()

            if len(rows) != 1:
                raise RuntimeError(
                    f"Expected 1 demo order, found {len(rows)}"
                )

            order_id, current_status = rows[0]

            print("=== DEMO ORDER RESET ===")
            print("Order ID:", order_id)
            print("Current status:", current_status)
            print("Original status:", ORIGINAL_STATUS)

            if current_status == ORIGINAL_STATUS:
                print("PASS: Order already has original status.")
                connection.rollback()
                return

            if current_status != DEMO_STATUS:
                raise RuntimeError(
                    "Unexpected status. Reset aborted."
                )

            if not args.apply:
                print("DRY RUN: No changes made.")
                print("Use --apply to restore the order.")
                connection.rollback()
                return

            cursor.execute(
                """
                UPDATE orders
                SET order_status = %s
                WHERE order_id = %s
                  AND order_status = %s
                """,
                (ORIGINAL_STATUS, order_id, DEMO_STATUS)
            )

            if cursor.rowcount != 1:
                raise RuntimeError(
                    "Unexpected affected row count."
                )

            cursor.execute(
                "SELECT order_status FROM orders WHERE order_id = %s",
                (order_id,)
            )
            restored_status = cursor.fetchone()[0]

            if restored_status != ORIGINAL_STATUS:
                raise RuntimeError("Restoration verification failed.")

            connection.commit()

            print("SUCCESS: Demo order restored!")
            print("Final status:", restored_status)

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


if __name__ == "__main__":
    main()
