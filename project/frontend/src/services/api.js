import axios from 'axios'
import dayjs from 'dayjs'
import { mockMonthlySales, mockOrders } from '../data/mockData'

const configuredBaseUrl = import.meta.env.VITE_API_BASE_URL
export const isMockMode = import.meta.env.VITE_USE_MOCK_API === 'true'

const apiClient = axios.create({
  baseURL: configuredBaseUrl || '/api',
  timeout: 60000,
  headers: { 'Content-Type': 'application/json' },
})

let inMemoryOrders = structuredClone(mockOrders)

const wait = (milliseconds = 420) =>
  new Promise((resolve) => window.setTimeout(resolve, milliseconds))

const addComputedFields = (order) => {
  const itemValue = order.items.reduce((sum, item) => sum + item.price, 0)
  const freightValue = order.items.reduce(
    (sum, item) => sum + item.freight_value,
    0,
  )
  const paymentValue = order.payments.reduce(
    (sum, payment) => sum + payment.payment_value,
    0,
  )

  return {
    ...order,
    items_count: order.items.length,
    item_value: Number(itemValue.toFixed(2)),
    freight_value: Number(freightValue.toFixed(2)),
    payment_value: Number(paymentValue.toFixed(2)),
  }
}

const normalizeDetailResponse = (data) =>
  addComputedFields({
    ...data.order,
    items: (data.items || []).map((item) => ({
      ...item,
      category: item.product_category_name || 'unknown',
    })),
    payments: data.payments || [],
    review: data.reviews?.[0] || null,
  })

const normalizeListOrder = (order) => ({
  ...order,
  customer_id: order.customer_unique_id,
  items_count: null,
  item_value: null,
  freight_value: null,
})

export async function fetchOrders({ page = 1, pageSize = 10, filters = {} }) {
  if (!isMockMode) {
    const exactOrderId = filters.order_id?.trim()
    if (exactOrderId) {
      if (!/^[a-f0-9]{32}$/i.test(exactOrderId)) {
        throw new Error('Use the complete 32-character order ID.')
      }
      const order = await fetchOrder(exactOrderId)
      return { items: [order], total: 1, page: 1, page_size: pageSize }
    }

    const params = {
      page,
      per_page: pageSize,
      customer_id: filters.customer_id,
      status: filters.order_status,
      start_date: filters.date_range?.[0]?.format('YYYY-MM-DD'),
      end_date: filters.date_range?.[1]?.format('YYYY-MM-DD'),
    }
    const { data } = await apiClient.get('/orders', { params })
    return {
      items: (data.data || []).map(normalizeListOrder),
      total: data.total,
      page: data.page,
      page_size: data.per_page,
    }
  }

  await wait()
  let rows = inMemoryOrders.map(addComputedFields)

  if (filters.order_id) {
    const value = filters.order_id.toLowerCase().trim()
    rows = rows.filter((order) => order.order_id.toLowerCase().includes(value))
  }

  if (filters.customer_id) {
    const value = filters.customer_id.toLowerCase().trim()
    rows = rows.filter((order) =>
      order.customer_id.toLowerCase().includes(value),
    )
  }

  if (filters.order_status) {
    rows = rows.filter(
      (order) => order.order_status === filters.order_status,
    )
  }

  if (filters.date_range?.length === 2) {
    const [start, end] = filters.date_range
    rows = rows.filter((order) => {
      const purchaseDate = dayjs(order.order_purchase_timestamp)
      return (
        !purchaseDate.isBefore(start.startOf('day')) &&
        !purchaseDate.isAfter(end.endOf('day'))
      )
    })
  }

  const startIndex = (page - 1) * pageSize
  return {
    items: rows.slice(startIndex, startIndex + pageSize),
    total: rows.length,
    page,
    page_size: pageSize,
  }
}

export async function fetchOrder(orderId) {
  if (!isMockMode) {
    const { data } = await apiClient.get(`/orders/${orderId}`)
    return normalizeDetailResponse(data)
  }

  await wait(240)
  const order = inMemoryOrders.find((item) => item.order_id === orderId)
  if (!order) throw new Error('Order not found')
  return addComputedFields(structuredClone(order))
}

export async function updateOrderStatus(orderId, orderStatus) {
  if (!isMockMode) {
    await apiClient.patch(`/orders/${orderId}/status`, {
      order_status: orderStatus,
    })
    return fetchOrder(orderId)
  }

  await wait(500)
  inMemoryOrders = inMemoryOrders.map((order) =>
    order.order_id === orderId
      ? { ...order, order_status: orderStatus }
      : order,
  )
  return fetchOrder(orderId)
}

export async function fetchDashboardSummary() {
  if (!isMockMode) {
    const [ordersResponse, trendsResponse, deliveryResponse] =
      await Promise.all([
        apiClient.get('/orders', { params: { page: 1, per_page: 1 } }),
        apiClient.get('/orders/monthly-trends'),
        apiClient.get('/orders/delivery-analysis'),
      ])

    const allTrends = trendsResponse.data.monthly_trends || []
    const monthlySales = allTrends.slice(-6).map((item) => ({
      month: item.month,
      revenue: Number(item.total_sales || 0),
      orders: Number(item.order_count || 0),
    }))
    const merchandiseValue = allTrends.reduce(
      (sum, item) => sum + Number(item.total_sales || 0),
      0,
    )

    return {
      total_orders: Number(ordersResponse.data.total || 0),
      merchandise_value: merchandiseValue,
      active_sellers: 3095,
      on_time_rate: Number(
        deliveryResponse.data.on_time_delivery_rate || 0,
      ),
      monthly_sales: monthlySales,
      status_breakdown: [
        { status: 'Delivered', value: 96478 },
        { status: 'Shipped', value: 1107 },
        { status: 'Canceled', value: 625 },
        { status: 'Other', value: 1231 },
      ],
    }
  }

  await wait(350)
  const orders = inMemoryOrders.map(addComputedFields)
  const delivered = orders.filter(
    (order) => order.order_status === 'delivered',
  )
  const onTime = delivered.filter(
    (order) =>
      order.order_delivered_customer_date &&
      dayjs(order.order_delivered_customer_date).isBefore(
        dayjs(order.order_estimated_delivery_date).add(1, 'day'),
      ),
  )

  return {
    total_orders: 99441,
    merchandise_value: 13591643.7,
    active_sellers: 3095,
    on_time_rate: Number(((onTime.length / delivered.length) * 100).toFixed(1)),
    monthly_sales: mockMonthlySales,
    status_breakdown: [
      { status: 'Delivered', value: 96478 },
      { status: 'Shipped', value: 1107 },
      { status: 'Canceled', value: 625 },
      { status: 'Other', value: 1231 },
    ],
  }
}

const mockCustomers = [
  {
    customer_id: '9ef432eb6251297304e76186b10a928d',
    customer_unique_id: '7c396fd4830fd04220f754e42b4e5bff',
    customer_city: 'sao paulo',
    customer_state: 'SP',
    order_count: 2,
    latest_purchase: '2017-10-02T10:56:33',
  },
]

const mockProducts = [
  {
    product_id: '87285b34884572647811a353c7ac498a',
    category_english: 'housewares',
    product_category_name: 'utilidades_domesticas',
    product_photos_qty: 4,
    product_weight_g: 500,
    product_length_cm: 19,
    product_height_cm: 8,
    product_width_cm: 13,
    order_count: 1,
    total_sales: 29.99,
  },
]

const mockSellers = [
  {
    seller_id: '3504c0cb71d7fa48d967e0e4c94d59d9',
    seller_city: 'maua',
    seller_state: 'SP',
    total_orders: 53,
    total_sales: 6240.8,
    avg_review_score: 4.1,
  },
]

export async function fetchCustomers({ page = 1, pageSize = 10, filters = {} }) {
  if (!isMockMode) {
    const { data } = await apiClient.get('/customers', {
      params: {
        page,
        per_page: pageSize,
        search: filters.search,
        state: filters.state,
        city: filters.city,
      },
    })
    return {
      items: data.data || [],
      total: Number(data.total || 0),
      page: data.page,
      page_size: data.per_page,
    }
  }

  await wait()
  return { items: mockCustomers, total: mockCustomers.length, page: 1, page_size: pageSize }
}

export async function fetchCustomerOrders(customerUniqueId) {
  if (!isMockMode) {
    const { data } = await apiClient.get(`/customers/${customerUniqueId}/orders`)
    return data
  }

  await wait(240)
  return {
    customer_id: customerUniqueId,
    total: mockOrders.length,
    data: mockOrders.map((order) => ({
      order_id: order.order_id,
      order_status: order.order_status,
      order_purchase_timestamp: order.order_purchase_timestamp,
      order_estimated_delivery_date: order.order_estimated_delivery_date,
      order_delivered_customer_date: order.order_delivered_customer_date,
    })),
  }
}

export async function fetchProducts({ page = 1, pageSize = 10, filters = {} }) {
  if (!isMockMode) {
    const { data } = await apiClient.get('/products', {
      params: {
        page,
        per_page: pageSize,
        search: filters.search,
        category: filters.category,
      },
    })
    return {
      items: data.data || [],
      total: Number(data.total || 0),
      page: data.page,
      page_size: data.per_page,
    }
  }

  await wait()
  return { items: mockProducts, total: mockProducts.length, page: 1, page_size: pageSize }
}

export async function fetchProductCategories() {
  if (!isMockMode) {
    const { data } = await apiClient.get('/products/categories')
    return data.categories || []
  }
  return [{ category_name: 'utilidades_domesticas', category_name_english: 'housewares' }]
}

export async function fetchSellers({ page = 1, pageSize = 10, filters = {} }) {
  if (!isMockMode) {
    const { data } = await apiClient.get('/sellers', {
      params: {
        page,
        per_page: pageSize,
        search: filters.search,
        state: filters.state,
        city: filters.city,
        min_orders: filters.min_orders,
      },
    })
    return {
      items: data.data || [],
      total: Number(data.total || 0),
      page: data.page,
      page_size: data.per_page,
    }
  }

  await wait()
  return { items: mockSellers, total: mockSellers.length, page: 1, page_size: pageSize }
}

export async function fetchAnalytics() {
  if (!isMockMode) {
    const [trends, delivery, sellers, reviews, payments, geography] =
      await Promise.all([
        apiClient.get('/orders/monthly-trends'),
        apiClient.get('/orders/delivery-analysis'),
        apiClient.get('/sellers/top', { params: { top_n: 8 } }),
        apiClient.get('/reviews/distribution'),
        apiClient.get('/payments/methods'),
        apiClient.get('/geography/customer-distribution'),
      ])

    return {
      monthly_trends: trends.data.monthly_trends || [],
      delivery: delivery.data,
      top_sellers: sellers.data.top_sellers || [],
      review_distribution: reviews.data.distribution || [],
      payment_methods: payments.data.payment_methods || [],
      geography: geography.data.geography || [],
    }
  }

  await wait()
  return {
    monthly_trends: mockMonthlySales.map((item) => ({
      month: item.month,
      order_count: item.orders,
      total_sales: item.revenue,
    })),
    delivery: {
      total_delivered: 96470,
      on_time_delivery_rate: 91.89,
      late_order_count: 7822,
      avg_fulfillment_days: 12.1,
      avg_delay_days: 9.6,
    },
    top_sellers: mockSellers,
    review_distribution: [
      { review_score: 5, count: 57000, percentage: 57.4 },
      { review_score: 4, count: 19000, percentage: 19.1 },
      { review_score: 3, count: 8200, percentage: 8.3 },
      { review_score: 2, count: 3200, percentage: 3.2 },
      { review_score: 1, count: 11824, percentage: 11.9 },
    ],
    payment_methods: [
      { payment_type: 'credit_card', usage_count: 76795, total_amount: 12542084 },
      { payment_type: 'boleto', usage_count: 19784, total_amount: 2869369 },
    ],
    geography: [],
  }
}

export default apiClient
