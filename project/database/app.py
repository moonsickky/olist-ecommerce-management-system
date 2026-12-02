from fastapi import FastAPI, Query, HTTPException
from pydantic import BaseModel
import pymysql
import os
from datetime import date
from typing import Literal, Optional

app = FastAPI(title="Olist Backend API", version="1.0.0")

VALID_ORDER_STATUSES = {
    "created",
    "approved",
    "invoiced",
    "processing",
    "shipped",
    "delivered",
    "unavailable",
    "canceled",
}


class OrderStatusUpdate(BaseModel):
    order_status: str

# ========== 数据库连接函数 ==========

def get_db_connection():
    """连接到本地 MariaDB 数据库"""
    config = {
        "user": os.getenv("OLIST_DB_USER", "root"),
        "password": os.getenv("OLIST_DB_PASSWORD", ""),
        "database": os.getenv("OLIST_DB_NAME", "olist_db"),
        "charset": "utf8mb4",
        "cursorclass": pymysql.cursors.DictCursor,
    }

    socket_path = os.getenv("OLIST_DB_SOCKET")
    if socket_path:
        config["unix_socket"] = socket_path
    else:
        config["host"] = os.getenv("OLIST_DB_HOST", "127.0.0.1")
        config["port"] = int(os.getenv("OLIST_DB_PORT", "3306"))

    connection = pymysql.connect(
        **config
    )
    return connection


# ========== 核心查询 Q01 - Q06 ==========

@app.get("/")
def read_root():
    """根路径健康检查"""
    return {"message": "Olist API is running", "status": "ok"}


@app.get("/api/orders")
def get_orders(
    page: int = Query(1, ge=1, description="页码"),
    per_page: int = Query(20, ge=1, le=100, description="每页条数"),
    status: Optional[str] = Query(None, description="订单状态筛选"),
    start_date: Optional[date] = Query(None, description="起始日期 (YYYY-MM-DD)"),
    end_date: Optional[date] = Query(None, description="结束日期 (YYYY-MM-DD)"),
    customer_id: Optional[str] = Query(None, description="客户ID筛选")
):
    """
    Q01: 订单列表 - 支持分页、状态筛选、日期范围筛选、客户ID筛选
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # 构建动态WHERE条件
            where_clauses = []
            params = []

            if status:
                where_clauses.append("o.order_status = %s")
                params.append(status)
            if start_date:
                where_clauses.append("o.order_purchase_timestamp >= %s")
                params.append(start_date)
            if end_date:
                where_clauses.append("o.order_purchase_timestamp <= %s")
                params.append(end_date)
            if customer_id:
                where_clauses.append("c.customer_unique_id = %s")
                params.append(customer_id)

            where_sql = ""
            if where_clauses:
                where_sql = "WHERE " + " AND ".join(where_clauses)

            # 查询总数
            count_sql = f"""
                SELECT COUNT(*) AS total
                FROM orders o
                JOIN customers c ON o.customer_id = c.customer_id
                {where_sql}
            """
            cursor.execute(count_sql, params)
            total = cursor.fetchone()["total"]

            # 查询分页数据
            offset = (page - 1) * per_page
            data_sql = f"""
                SELECT o.order_id, o.order_status, o.order_purchase_timestamp,
                       o.order_approved_at, o.order_delivered_carrier_date,
                       o.order_delivered_customer_date, o.order_estimated_delivery_date,
                       c.customer_unique_id, c.customer_city, c.customer_state
                FROM orders o
                JOIN customers c ON o.customer_id = c.customer_id
                {where_sql}
                ORDER BY o.order_purchase_timestamp DESC
                LIMIT %s OFFSET %s
            """
            params.extend([per_page, offset])
            cursor.execute(data_sql, params)
            orders = cursor.fetchall()

        return {
            "total": total,
            "page": page,
            "per_page": per_page,
            "data": orders
        }
    finally:
        conn.close()


def get_order_detail(order_id: str):
    """
    Q02: 订单详情 - 返回订单基本信息、商品明细、支付记录、评价
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # 1. 订单基本信息
            cursor.execute("""
                SELECT o.*, c.customer_unique_id, c.customer_city, c.customer_state
                FROM orders o
                JOIN customers c ON o.customer_id = c.customer_id
                WHERE o.order_id = %s
            """, (order_id,))
            order = cursor.fetchone()
            if not order:
                raise HTTPException(status_code=404, detail="Order not found")

            # 2. 商品明细
            cursor.execute("""
                SELECT oi.*, p.product_category_name
                FROM order_items oi
                LEFT JOIN products p ON oi.product_id = p.product_id
                WHERE oi.order_id = %s
            """, (order_id,))
            items = cursor.fetchall()

            # 3. 支付记录
            cursor.execute("""
                SELECT * FROM payments WHERE order_id = %s
            """, (order_id,))
            payments = cursor.fetchall()

            # 4. 评价
            cursor.execute("""
                SELECT * FROM reviews WHERE order_id = %s
            """, (order_id,))
            reviews = cursor.fetchall()

        return {
            "order": order,
            "items": items,
            "payments": payments,
            "reviews": reviews
        }
    finally:
        conn.close()


@app.patch("/api/orders/{order_id}/status")
def update_order_status(order_id: str, payload: OrderStatusUpdate):
    """Q01: Correct a verified order status in the database copy."""
    new_status = payload.order_status.strip().lower()
    if new_status not in VALID_ORDER_STATUSES:
        raise HTTPException(
            status_code=422,
            detail=f"Invalid order status: {payload.order_status}",
        )

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT order_status FROM orders WHERE order_id = %s FOR UPDATE",
                (order_id,),
            )
            current = cursor.fetchone()
            if not current:
                raise HTTPException(status_code=404, detail="Order not found")

            previous_status = current["order_status"]
            if previous_status != new_status:
                cursor.execute(
                    "UPDATE orders SET order_status = %s WHERE order_id = %s",
                    (new_status, order_id),
                )

        conn.commit()
        return {
            "order_id": order_id,
            "previous_status": previous_status,
            "order_status": new_status,
            "updated": previous_status != new_status,
        }
    except HTTPException:
        conn.rollback()
        raise
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


@app.get("/api/customers")
def get_customers(
    search: Optional[str] = Query(None, description="客户 ID 或唯一客户 ID"),
    state: Optional[str] = Query(None, min_length=2, max_length=2),
    city: Optional[str] = Query(None),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
):
    """客户目录 - 支持 ID、州和城市筛选，并返回关联订单统计。"""
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clauses = []
            params = []

            if search:
                value = f"%{search.strip()}%"
                where_clauses.append(
                    "(c.customer_id LIKE %s OR c.customer_unique_id LIKE %s)"
                )
                params.extend([value, value])
            if state:
                where_clauses.append("c.customer_state = %s")
                params.append(state.strip().upper())
            if city:
                where_clauses.append("c.customer_city LIKE %s")
                params.append(f"%{city.strip().lower()}%")

            where_sql = (
                "WHERE " + " AND ".join(where_clauses)
                if where_clauses else ""
            )

            cursor.execute(
                f"SELECT COUNT(*) AS total FROM customers c {where_sql}",
                params,
            )
            total = cursor.fetchone()["total"]

            offset = (page - 1) * per_page
            cursor.execute(f"""
                SELECT
                    c.customer_id,
                    c.customer_unique_id,
                    c.customer_city,
                    c.customer_state,
                    COALESCE(stats.order_count, 0) AS order_count,
                    stats.latest_purchase
                FROM customers c
                LEFT JOIN (
                    SELECT
                        c2.customer_unique_id,
                        COUNT(DISTINCT o.order_id) AS order_count,
                        MAX(o.order_purchase_timestamp) AS latest_purchase
                    FROM customers c2
                    LEFT JOIN orders o ON o.customer_id = c2.customer_id
                    GROUP BY c2.customer_unique_id
                ) stats ON stats.customer_unique_id = c.customer_unique_id
                {where_sql}
                ORDER BY stats.latest_purchase DESC, c.customer_id
                LIMIT %s OFFSET %s
            """, [*params, per_page, offset])
            customers = cursor.fetchall()

        return {
            "total": total,
            "page": page,
            "per_page": per_page,
            "data": customers,
        }
    finally:
        conn.close()


@app.get("/api/customers/{customer_id}/orders")
def get_customer_orders(
    customer_id: str,
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100)
):
    """
    Q03: 客户订单历史 - 查询某个客户的所有订单
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # 先确认客户存在
            cursor.execute("""
                SELECT customer_unique_id FROM customers
                WHERE customer_unique_id = %s
            """, (customer_id,))
            if not cursor.fetchone():
                raise HTTPException(status_code=404, detail="Customer not found")

            # 查询总数
            cursor.execute("""
                SELECT COUNT(*) AS total
                FROM orders o
                JOIN customers c ON o.customer_id = c.customer_id
                WHERE c.customer_unique_id = %s
            """, (customer_id,))
            total = cursor.fetchone()["total"]

            # 查询分页数据
            offset = (page - 1) * per_page
            cursor.execute("""
                SELECT o.order_id, o.order_status, o.order_purchase_timestamp,
                       o.order_estimated_delivery_date, o.order_delivered_customer_date
                FROM orders o
                JOIN customers c ON o.customer_id = c.customer_id
                WHERE c.customer_unique_id = %s
                ORDER BY o.order_purchase_timestamp DESC
                LIMIT %s OFFSET %s
            """, (customer_id, per_page, offset))
            orders = cursor.fetchall()

        return {
            "customer_id": customer_id,
            "total": total,
            "page": page,
            "per_page": per_page,
            "data": orders
        }
    finally:
        conn.close()


@app.get("/api/sellers")
def get_sellers(
    search: Optional[str] = Query(None, description="卖家 ID"),
    state: Optional[str] = Query(None, min_length=2, max_length=2),
    city: Optional[str] = Query(None),
    min_orders: int = Query(0, ge=0),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
):
    """卖家目录 - 返回已送达订单的订单量、销售额和平均评分。"""
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clauses = []
            params = []

            if search:
                where_clauses.append("s.seller_id LIKE %s")
                params.append(f"%{search.strip()}%")
            if state:
                where_clauses.append("s.seller_state = %s")
                params.append(state.strip().upper())
            if city:
                where_clauses.append("s.seller_city LIKE %s")
                params.append(f"%{city.strip().lower()}%")

            where_sql = (
                "WHERE " + " AND ".join(where_clauses)
                if where_clauses else ""
            )

            base_sql = f"""
                FROM sellers s
                LEFT JOIN order_items oi ON oi.seller_id = s.seller_id
                LEFT JOIN orders o
                    ON o.order_id = oi.order_id
                   AND o.order_status = 'delivered'
                LEFT JOIN (
                    SELECT order_id, AVG(review_score) AS review_score
                    FROM reviews
                    GROUP BY order_id
                ) review_stats ON review_stats.order_id = o.order_id
                {where_sql}
                GROUP BY s.seller_id, s.seller_city, s.seller_state
                HAVING COUNT(DISTINCT o.order_id) >= %s
            """

            offset = (page - 1) * per_page
            cursor.execute(f"""
                SELECT
                    s.seller_id,
                    s.seller_city,
                    s.seller_state,
                    COUNT(DISTINCT o.order_id) AS total_orders,
                    ROUND(COALESCE(SUM(CASE WHEN o.order_id IS NOT NULL THEN oi.price ELSE 0 END), 0), 2) AS total_sales,
                    ROUND(AVG(review_stats.review_score), 2) AS avg_review_score,
                    COUNT(*) OVER() AS full_count
                {base_sql}
                ORDER BY total_sales DESC, s.seller_id
                LIMIT %s OFFSET %s
            """, [*params, min_orders, per_page, offset])
            sellers = cursor.fetchall()
            total = sellers[0]["full_count"] if sellers else 0
            for seller in sellers:
                seller.pop("full_count", None)

        return {
            "total": total,
            "page": page,
            "per_page": per_page,
            "data": sellers,
        }
    finally:
        conn.close()


@app.get("/api/sellers/top")
def get_top_sellers(
    top_n: int = Query(10, ge=1, le=50, description="返回前N名卖家"),
    start_date: Optional[date] = Query(None),
    end_date: Optional[date] = Query(None)
):
    """
    Q04: 卖家表现排名 - 按销售额或订单量排名
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clauses = []
            params = []

            if start_date:
                where_clauses.append("o.order_purchase_timestamp >= %s")
                params.append(start_date)
            if end_date:
                where_clauses.append("o.order_purchase_timestamp <= %s")
                params.append(end_date)

            where_sql = ""
            if where_clauses:
                where_sql = "AND " + " AND ".join(where_clauses)

            cursor.execute(f"""
                SELECT s.seller_id, s.seller_city, s.seller_state,
                       COUNT(DISTINCT oi.order_id) AS total_orders,
                       SUM(oi.price) AS total_sales,
                       AVG(review_stats.review_score) AS avg_review_score
                FROM sellers s
                JOIN order_items oi ON s.seller_id = oi.seller_id
                JOIN orders o ON oi.order_id = o.order_id
                LEFT JOIN (
                    SELECT order_id, AVG(review_score) AS review_score
                    FROM reviews
                    GROUP BY order_id
                ) review_stats ON o.order_id = review_stats.order_id
                WHERE o.order_status = 'delivered'
                {where_sql}
                GROUP BY s.seller_id, s.seller_city, s.seller_state
                ORDER BY total_sales DESC
                LIMIT %s
            """, [*params, top_n])
            sellers = cursor.fetchall()

        return {"top_sellers": sellers}
    finally:
        conn.close()


@app.get("/api/products")
def get_products(
    search: Optional[str] = Query(None, description="商品 ID"),
    category: Optional[str] = Query(None),
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
):
    """商品目录 - 返回分类翻译、物理属性和订单统计。"""
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clauses = []
            params = []

            if search:
                where_clauses.append("p.product_id LIKE %s")
                params.append(f"%{search.strip()}%")
            if category:
                where_clauses.append(
                    "(p.product_category_name = %s OR pc.product_category_name_english = %s)"
                )
                params.extend([category, category])

            where_sql = (
                "WHERE " + " AND ".join(where_clauses)
                if where_clauses else ""
            )

            cursor.execute(f"""
                SELECT COUNT(*) AS total
                FROM products p
                LEFT JOIN product_categories pc
                    ON pc.product_category_name = p.product_category_name
                {where_sql}
            """, params)
            total = cursor.fetchone()["total"]

            offset = (page - 1) * per_page
            cursor.execute(f"""
                SELECT
                    p.product_id,
                    p.product_category_name,
                    COALESCE(
                        pc.product_category_name_english,
                        p.product_category_name,
                        'unknown'
                    ) AS category_english,
                    p.product_photos_qty,
                    p.product_weight_g,
                    p.product_length_cm,
                    p.product_height_cm,
                    p.product_width_cm,
                    COUNT(DISTINCT oi.order_id) AS order_count,
                    ROUND(COALESCE(SUM(oi.price), 0), 2) AS total_sales
                FROM products p
                LEFT JOIN product_categories pc
                    ON pc.product_category_name = p.product_category_name
                LEFT JOIN order_items oi ON oi.product_id = p.product_id
                {where_sql}
                GROUP BY
                    p.product_id,
                    p.product_category_name,
                    pc.product_category_name_english,
                    p.product_photos_qty,
                    p.product_weight_g,
                    p.product_length_cm,
                    p.product_height_cm,
                    p.product_width_cm
                ORDER BY order_count DESC, p.product_id
                LIMIT %s OFFSET %s
            """, [*params, per_page, offset])
            products = cursor.fetchall()

        return {
            "total": total,
            "page": page,
            "per_page": per_page,
            "data": products,
        }
    finally:
        conn.close()


@app.get("/api/products/categories")
def get_product_categories():
    """
    Q05: 产品类别统计 - 各类别的产品数量、平均价格等
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    COALESCE(p.product_category_name, 'unknown') AS category_name,
                    COALESCE(
                        pc.product_category_name_english,
                        p.product_category_name,
                        'unknown'
                    ) AS category_name_english,
                    COUNT(DISTINCT p.product_id) AS product_count,
                    COUNT(DISTINCT oi.order_id) AS order_count,
                    ROUND(AVG(oi.price), 2) AS avg_price,
                    ROUND(AVG(oi.freight_value), 2) AS avg_freight,
                    ROUND(SUM(oi.price), 2) AS total_sales
                FROM products p
                LEFT JOIN product_categories pc
                    ON pc.product_category_name = p.product_category_name
                LEFT JOIN order_items oi ON p.product_id = oi.product_id
                GROUP BY p.product_category_name, pc.product_category_name_english
                ORDER BY product_count DESC
            """)
            categories = cursor.fetchall()

        return {"categories": categories}
    finally:
        conn.close()


# ========== Team analytics queries Q06, Q09 and Q11 ==========

def q11_filters(start_date, end_date, customer_state):
    """Build the shared date/state predicate used by the team analytics APIs."""
    if start_date > end_date:
        raise HTTPException(
            status_code=422,
            detail="start_date must be on or before end_date.",
        )

    where_sql = (
        "o.order_purchase_timestamp >= %s "
        "AND o.order_purchase_timestamp < DATE_ADD(%s, INTERVAL 1 DAY)"
    )
    params = [start_date, end_date]
    state = (customer_state or "").strip().upper()
    if state:
        where_sql += " AND c.customer_state = %s"
        params.append(state)
    return where_sql, params


@app.get("/api/analytics/fulfillment/summary")
def get_fulfillment_summary(
    start_date: date,
    end_date: date,
    customer_state: Optional[str] = None,
    group_by: Literal["overall", "state"] = "overall",
):
    """Return fulfillment metrics overall or by customer state."""
    where_sql, params = q11_filters(start_date, end_date, customer_state)
    state_col = "c.customer_state" if group_by == "state" else "NULL"
    group_sql = (
        "GROUP BY customer_state ORDER BY customer_state"
        if group_by == "state"
        else ""
    )

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(f"""
                WITH selected_orders AS (
                    SELECT {state_col} AS customer_state,
                           o.order_status AS status,
                           o.order_purchase_timestamp AS purchased_at,
                           o.order_estimated_delivery_date AS expected_at,
                           o.order_delivered_customer_date AS delivered_at
                    FROM orders AS o
                    LEFT JOIN customers AS c ON c.customer_id = o.customer_id
                    WHERE {where_sql}
                ), delivery_flags AS (
                    SELECT *,
                           (status = 'delivered' AND expected_at IS NOT NULL
                            AND delivered_at IS NOT NULL) AS valid_delivery
                    FROM selected_orders
                )
                SELECT customer_state,
                       COUNT(CASE WHEN valid_delivery THEN 1 END)
                           AS valid_delivered_order_count,
                       COUNT(CASE WHEN valid_delivery AND delivered_at <= expected_at
                                  THEN 1 END) AS on_time_order_count,
                       COUNT(CASE WHEN valid_delivery AND delivered_at > expected_at
                                  THEN 1 END) AS late_order_count,
                       COUNT(CASE WHEN status <> 'delivered' THEN 1 END)
                           AS undelivered_order_count,
                       ROUND(100.0 * AVG(CASE WHEN valid_delivery
                           THEN delivered_at > expected_at END), 2) AS late_order_pct,
                       ROUND(AVG(CASE WHEN valid_delivery
                           THEN TIMESTAMPDIFF(SECOND, purchased_at, delivered_at)
                       END) / 86400.0, 2) AS avg_fulfillment_days
                FROM delivery_flags
                {group_sql}
            """, params)
            return {"group_by": group_by, "data": cursor.fetchall()}
    finally:
        conn.close()


@app.get("/api/analytics/fulfillment/exceptions")
def get_fulfillment_exceptions(
    start_date: date,
    end_date: date,
    customer_state: Optional[str] = None,
    kind: Literal["late", "undelivered"] = "late",
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
):
    """List late or non-delivered orders using the summary filters."""
    where_sql, params = q11_filters(start_date, end_date, customer_state)
    if kind == "late":
        where_sql += """
            AND o.order_status = 'delivered'
            AND o.order_estimated_delivery_date IS NOT NULL
            AND o.order_delivered_customer_date IS NOT NULL
            AND o.order_delivered_customer_date > o.order_estimated_delivery_date
        """
        delay_seconds = """TIMESTAMPDIFF(
            SECOND, o.order_estimated_delivery_date, o.order_delivered_customer_date
        )"""
        delay_column = f"ROUND({delay_seconds} / 86400.0, 2)"
        order_sql = f"{delay_seconds} DESC, o.order_id"
    else:
        where_sql += " AND o.order_status <> 'delivered'"
        delay_column = "NULL"
        order_sql = "o.order_purchase_timestamp DESC, o.order_id"

    source_sql = f"""
        FROM orders AS o
        LEFT JOIN customers AS c ON c.customer_id = o.customer_id
        WHERE {where_sql}
    """
    offset = (page - 1) * per_page
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(f"SELECT COUNT(*) AS total {source_sql}", params)
            total = cursor.fetchone()["total"]
            cursor.execute(
                f"""
                SELECT o.order_id,
                       c.customer_state,
                       o.order_purchase_timestamp,
                       o.order_status,
                       o.order_estimated_delivery_date,
                       o.order_delivered_customer_date,
                       {delay_column} AS delay_days
                {source_sql}
                ORDER BY {order_sql}
                LIMIT %s OFFSET %s
                """,
                (*params, per_page, offset),
            )
            return {
                "kind": kind,
                "total": total,
                "page": page,
                "per_page": per_page,
                "data": cursor.fetchall(),
            }
    finally:
        conn.close()


@app.get("/api/analytics/sales/summary")
def get_sales_summary(
    start_date: date,
    end_date: date,
    granularity: Literal["summary", "day", "week", "month"] = "summary",
    customer_state: Optional[str] = None,
    order_status: Optional[str] = None,
):
    """Summarize merchandise sales and freight by purchase date."""
    where_sql, params = q11_filters(start_date, end_date, customer_state)
    status = (order_status or "").strip().lower()
    if status:
        where_sql += " AND o.order_status = %s"
        params.append(status)
    else:
        where_sql += " AND o.order_status <> 'canceled'"

    period_sql = {
        "summary": "NULL",
        "day": "DATE(o.order_purchase_timestamp)",
        "week": (
            "DATE_SUB(DATE(o.order_purchase_timestamp), "
            "INTERVAL WEEKDAY(o.order_purchase_timestamp) DAY)"
        ),
        "month": (
            "DATE_SUB(DATE(o.order_purchase_timestamp), "
            "INTERVAL (DAYOFMONTH(o.order_purchase_timestamp) - 1) DAY)"
        ),
    }[granularity]

    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                f"""
                WITH selected_orders AS (
                    SELECT o.order_id, {period_sql} AS period_start
                    FROM orders AS o
                    LEFT JOIN customers AS c ON c.customer_id = o.customer_id
                    WHERE {where_sql}
                )
                SELECT so.period_start,
                       COUNT(DISTINCT so.order_id) AS order_count,
                       COUNT(oi.order_item_id) AS items_sold,
                       COALESCE(SUM(oi.price), 0) AS product_sales,
                       COALESCE(SUM(oi.freight_value), 0) AS total_freight,
                       ROUND(
                           COALESCE(SUM(oi.price), 0)
                           / NULLIF(COUNT(DISTINCT so.order_id), 0),
                           2
                       ) AS avg_product_amount_per_order
                FROM selected_orders AS so
                LEFT JOIN order_items AS oi ON oi.order_id = so.order_id
                GROUP BY so.period_start
                ORDER BY so.period_start
                """,
                params,
            )
            return {"granularity": granularity, "data": cursor.fetchall()}
    finally:
        conn.close()


@app.get("/api/analytics/sellers/performance")
def get_seller_performance(
    start_date: date,
    end_date: date,
    seller_state: Optional[str] = None,
    seller_id: Optional[str] = None,
    rank_by: Literal["sales", "orders"] = "sales",
):
    """Rank sellers by merchandise sales or distinct order count."""
    where_sql, params = q11_filters(start_date, end_date, None)
    where_sql += " AND o.order_status <> 'canceled'"

    state = (seller_state or "").strip().upper()
    if state:
        where_sql += " AND s.seller_state = %s"
        params.append(state)

    seller = (seller_id or "").strip()
    seller_filter_sql = ""
    if seller:
        seller_filter_sql = "WHERE seller_id = %s"
        params.append(seller)

    rank_column = "product_sales" if rank_by == "sales" else "order_count"
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                f"""
                WITH seller_totals AS (
                    SELECT s.seller_id,
                           s.seller_state,
                           SUM(oi.price) AS product_sales,
                           COUNT(DISTINCT oi.order_id) AS order_count
                    FROM order_items AS oi
                    JOIN orders AS o ON o.order_id = oi.order_id
                    JOIN sellers AS s ON s.seller_id = oi.seller_id
                    WHERE {where_sql}
                    GROUP BY s.seller_id, s.seller_state
                ), ranked_sellers AS (
                    SELECT seller_id, seller_state, product_sales, order_count,
                           DENSE_RANK() OVER (ORDER BY {rank_column} DESC)
                               AS seller_rank
                    FROM seller_totals
                )
                SELECT seller_id, seller_state, product_sales, order_count, seller_rank
                FROM ranked_sellers
                {seller_filter_sql}
                ORDER BY seller_rank, seller_id
                """,
                params,
            )
            return {"rank_by": rank_by, "data": cursor.fetchall()}
    finally:
        conn.close()


@app.get("/api/orders/delivery-analysis")
def get_delivery_analysis(
    start_date: Optional[date] = Query(None),
    end_date: Optional[date] = Query(None)
):
    """
    Q06: 配送时效分析 - 准时送达率、平均延迟天数
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clauses = [
                "o.order_status = 'delivered'",
                "o.order_delivered_customer_date IS NOT NULL",
                "o.order_estimated_delivery_date IS NOT NULL",
            ]
            params = []

            if start_date:
                where_clauses.append("o.order_purchase_timestamp >= %s")
                params.append(start_date)
            if end_date:
                where_clauses.append(
                    "o.order_purchase_timestamp < DATE_ADD(%s, INTERVAL 1 DAY)"
                )
                params.append(end_date)

            where_sql = "WHERE " + " AND ".join(where_clauses)

            cursor.execute(f"""
                SELECT
                    COUNT(*) AS total_delivered,
                    SUM(CASE WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS on_time,
                    SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS late,
                    ROUND(AVG(
                        TIMESTAMPDIFF(SECOND, o.order_purchase_timestamp, o.order_delivered_customer_date)
                    ) / 86400.0, 2) AS avg_fulfillment_days,
                    ROUND(AVG(CASE
                        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
                        THEN TIMESTAMPDIFF(SECOND, o.order_estimated_delivery_date, o.order_delivered_customer_date) / 86400.0
                    END), 2) AS avg_delay_days
                FROM orders o
                {where_sql}
            """, params)
            analysis = cursor.fetchone()

        return {
            "total_delivered": analysis["total_delivered"],
            "on_time_delivery_rate": round(analysis["on_time"] / analysis["total_delivered"] * 100, 2) if analysis["total_delivered"] > 0 else 0,
            "late_order_count": analysis["late"],
            "avg_fulfillment_days": analysis["avg_fulfillment_days"] or 0,
            "avg_delay_days": analysis["avg_delay_days"] or 0,
        }
    finally:
        conn.close()


# ========== 扩展查询 E01 - E06 ==========

@app.get("/api/reviews/distribution")
def get_review_distribution():
    """
    E01: 评价分布统计 - 各评分等级的订单数和占比
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    review_score,
                    COUNT(*) AS count,
                    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS percentage
                FROM reviews
                GROUP BY review_score
                ORDER BY review_score DESC
            """)
            distribution = cursor.fetchall()

        return {"distribution": distribution}
    finally:
        conn.close()


@app.get("/api/payments/methods")
def get_payment_methods():
    """
    E02: 支付方式统计 - 各支付方式的使用次数和总额
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    payment_type,
                    COUNT(*) AS usage_count,
                    ROUND(SUM(payment_value), 2) AS total_amount,
                    ROUND(AVG(payment_value), 2) AS avg_amount
                FROM payments
                GROUP BY payment_type
                ORDER BY usage_count DESC
            """)
            methods = cursor.fetchall()

        return {"payment_methods": methods}
    finally:
        conn.close()


@app.get("/api/geography/customer-distribution")
def get_customer_geography():
    """
    E03: 客户地理分布 - 各州/城市的客户数量和订单量
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    c.customer_state,
                    c.customer_city,
                    COUNT(DISTINCT c.customer_unique_id) AS customer_count,
                    COUNT(DISTINCT o.order_id) AS order_count
                FROM customers c
                LEFT JOIN orders o ON c.customer_id = o.customer_id
                GROUP BY c.customer_state, c.customer_city
                ORDER BY customer_count DESC
                LIMIT 50
            """)
            geography = cursor.fetchall()

        return {"geography": geography}
    finally:
        conn.close()


@app.get("/api/orders/monthly-trends")
def get_monthly_trends(
    year: Optional[int] = Query(None, description="指定年份")
):
    """
    E04: 月度趋势分析 - 每月订单量和销售额变化
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            where_clause = ""
            params = []
            if year:
                where_clause = "WHERE YEAR(o.order_purchase_timestamp) = %s"
                params.append(year)

            cursor.execute(f"""
                SELECT
                    DATE_FORMAT(o.order_purchase_timestamp, '%%Y-%%m') AS month,
                    COUNT(DISTINCT o.order_id) AS order_count,
                    ROUND(SUM(oi.price), 2) AS total_sales,
                    ROUND(AVG(oi.price), 2) AS avg_order_value
                FROM orders o
                LEFT JOIN order_items oi ON o.order_id = oi.order_id
                {where_clause}
                GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%%Y-%%m')
                ORDER BY month
            """, params)
            trends = cursor.fetchall()

        return {"monthly_trends": trends}
    finally:
        conn.close()


# Register the dynamic order-detail route after the static /api/orders/*
# analytics routes so values such as "delivery-analysis" are not treated as
# order IDs by Starlette's first-match routing.
app.add_api_route(
    "/api/orders/{order_id}",
    get_order_detail,
    methods=["GET"],
    name="get_order_detail",
)


@app.get("/api/products/return-rate")
def get_product_return_rate(
    min_orders: int = Query(5, ge=1, description="最低订单数门槛")
):
    """
    E05: 产品退货率分析 - 基于评价分数推断的退货倾向
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    p.product_id,
                    COALESCE(p.product_category_name, 'unknown') AS category,
                    COUNT(DISTINCT oi.order_id) AS total_orders,
                    ROUND(AVG(r.review_score), 2) AS avg_review_score,
                    SUM(CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END) AS low_score_count,
                    ROUND(
                        SUM(CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END) * 100.0 /
                        NULLIF(COUNT(DISTINCT oi.order_id), 0), 2
                    ) AS return_rate_percentage
                FROM products p
                JOIN order_items oi ON p.product_id = oi.product_id
                JOIN orders o ON oi.order_id = o.order_id
                LEFT JOIN reviews r ON o.order_id = r.order_id
                WHERE o.order_status = 'delivered'
                GROUP BY p.product_id, p.product_category_name
                HAVING total_orders >= %s
                ORDER BY return_rate_percentage DESC
                LIMIT 20
            """, (min_orders,))
            products = cursor.fetchall()

        return {"products_return_rate": products}
    finally:
        conn.close()


@app.get("/api/products/low-rating-rate", summary="Get Product Low-Rating Rate")
def get_product_low_rating_rate(
    min_orders: int = Query(5, ge=1, description="最低订单数门槛"),
):
    """Return products with the highest share of delivered 1-2 star orders."""
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                WITH product_orders AS (
                    SELECT DISTINCT oi.product_id, oi.order_id
                    FROM order_items oi
                    JOIN orders o ON oi.order_id = o.order_id
                    WHERE o.order_status = 'delivered'
                ), order_reviews AS (
                    SELECT order_id, AVG(review_score) AS review_score
                    FROM reviews
                    GROUP BY order_id
                )
                SELECT
                    p.product_id,
                    COALESCE(p.product_category_name, 'unknown') AS category,
                    COUNT(po.order_id) AS total_orders,
                    ROUND(AVG(r.review_score), 2) AS avg_review_score,
                    COUNT(CASE WHEN r.review_score BETWEEN 1 AND 2 THEN 1 END)
                        AS low_score_count,
                    ROUND(
                        COUNT(CASE WHEN r.review_score BETWEEN 1 AND 2 THEN 1 END)
                        * 100.0 / NULLIF(COUNT(po.order_id), 0),
                        2
                    ) AS low_rating_rate_percentage
                FROM products p
                JOIN product_orders po ON p.product_id = po.product_id
                LEFT JOIN order_reviews r ON po.order_id = r.order_id
                GROUP BY p.product_id, p.product_category_name
                HAVING total_orders >= %s
                ORDER BY low_rating_rate_percentage DESC
                LIMIT 20
            """, (min_orders,))
            products = cursor.fetchall()

        return {"products_low_rating_rate": products}
    finally:
        conn.close()


@app.get("/api/customers/lifetime-value")
def get_customer_lifetime_value(
    top_n: int = Query(20, ge=1, le=100, description="返回前N名高价值客户")
):
    """
    E06: 客户终身价值分析 - 消费总额、订单频次、平均客单价
    """
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    c.customer_unique_id,
                    COUNT(DISTINCT o.order_id) AS order_count,
                    ROUND(SUM(oi.price), 2) AS total_spent,
                    ROUND(
                        SUM(oi.price) / NULLIF(COUNT(DISTINCT o.order_id), 0),
                        2
                    ) AS avg_order_value,
                    DATEDIFF(MAX(o.order_purchase_timestamp), MIN(o.order_purchase_timestamp)) AS active_days
                FROM customers c
                JOIN orders o ON c.customer_id = o.customer_id
                JOIN order_items oi ON o.order_id = oi.order_id
                WHERE o.order_status = 'delivered'
                GROUP BY c.customer_unique_id
                ORDER BY total_spent DESC
                LIMIT %s
            """, (top_n,))
            customers = cursor.fetchall()

        return {"top_customers": customers}
    finally:
        conn.close()
