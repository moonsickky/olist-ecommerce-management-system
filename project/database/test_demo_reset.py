
import os
import subprocess
import sys
from pathlib import Path

import pymysql

DATABASE_DIR = Path(__file__).resolve().parent
RESET_SCRIPT = DATABASE_DIR / "reset_demo_data.py"

ORDER_ID = "d3c8851a6651eeff2f73b0e011ac45d0"

def connect():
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


def get_status(connection):
    with connection.cursor() as cursor:
        cursor.execute(
            "SELECT order_status FROM orders WHERE order_id = %s",
            (ORDER_ID,)
        )
        row = cursor.fetchone()
        if row is None:
            raise RuntimeError("Demo order not found.")
        return row[0]


def main():
    print("=== AUTOMATED RESET TEST ===")

    connection = connect()

    try:
        # 1. Verify original status
        original = get_status(connection)
        print("Initial status:", original)

        if original != "processing":
            raise RuntimeError(
                "Unexpected initial status. Test aborted."
            )

        # 2. Update demo order
        with connection.cursor() as cursor:
            cursor.execute(
                """
                UPDATE orders
                SET order_status = 'shipped'
                WHERE order_id = %s
                  AND order_status = 'processing'
                """,
                (ORDER_ID,)
            )

            if cursor.rowcount != 1:
                raise RuntimeError("Update failed.")

        connection.commit()
        print("Updated status:", get_status(connection))

        # 3. Execute reset script
        print("\nRunning reset_demo_data.py --apply")

        subprocess.run(
            [sys.executable, str(RESET_SCRIPT), "--apply"],
            check=True
        )

        # 4. Verify restored status
        connection.commit()
        final_status = get_status(connection)

        print("\nFinal status:", final_status)

        if final_status != "processing":
            raise RuntimeError("Reset verification failed.")

        print("\nPASS: Automated reset test completed!")

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


if __name__ == "__main__":
    main()
