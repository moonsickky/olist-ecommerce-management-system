
import os
import pymysql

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

try:
    with connection.cursor() as cursor:
        cursor.execute("SELECT DATABASE(), VERSION()")
        result = cursor.fetchone()

        print("Database connection successful!")
        print("Database:", result[0])
        print("Version:", result[1])

finally:
    connection.close()
