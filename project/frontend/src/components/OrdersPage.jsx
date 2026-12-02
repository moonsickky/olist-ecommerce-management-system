import { useCallback, useEffect, useMemo, useState } from 'react'
import {
  App,
  Button,
  Card,
  DatePicker,
  Descriptions,
  Divider,
  Drawer,
  Empty,
  Form,
  Input,
  Rate,
  Select,
  Skeleton,
  Space,
  Table,
  Tabs,
  Tag,
  Typography,
} from 'antd'
import {
  EyeOutlined,
  ReloadOutlined,
  SearchOutlined,
  SyncOutlined,
} from '@ant-design/icons'
import dayjs from 'dayjs'
import {
  fetchOrder,
  fetchOrders,
  updateOrderStatus,
} from '../services/api'

const { RangePicker } = DatePicker
const { Text } = Typography

const statusColors = {
  delivered: 'green',
  shipped: 'blue',
  processing: 'cyan',
  approved: 'geekblue',
  invoiced: 'purple',
  created: 'default',
  canceled: 'red',
  unavailable: 'orange',
}

const statusOptions = [
  'created',
  'approved',
  'invoiced',
  'processing',
  'shipped',
  'delivered',
  'canceled',
  'unavailable',
].map((value) => ({
  value,
  label: value.charAt(0).toUpperCase() + value.slice(1),
}))

const brl = new Intl.NumberFormat('en-US', {
  style: 'currency',
  currency: 'BRL',
})

const formatDate = (value, includeTime = false) =>
  value
    ? dayjs(value).format(includeTime ? 'DD MMM YYYY, HH:mm' : 'DD MMM YYYY')
    : '—'

const shortId = (value) => `${value.slice(0, 8)}…${value.slice(-5)}`

function StatusTag({ status }) {
  return (
    <Tag color={statusColors[status] || 'default'}>
      {status.charAt(0).toUpperCase() + status.slice(1)}
    </Tag>
  )
}

function OrdersPage({ onOrderUpdated }) {
  const { message, modal } = App.useApp()
  const [form] = Form.useForm()
  const [rows, setRows] = useState([])
  const [total, setTotal] = useState(0)
  const [loading, setLoading] = useState(true)
  const [filters, setFilters] = useState({})
  const [pagination, setPagination] = useState({ page: 1, pageSize: 10 })
  const [drawerOpen, setDrawerOpen] = useState(false)
  const [drawerLoading, setDrawerLoading] = useState(false)
  const [selectedOrder, setSelectedOrder] = useState(null)
  const [nextStatus, setNextStatus] = useState()
  const [updatingStatus, setUpdatingStatus] = useState(false)

  const loadOrders = useCallback(async () => {
    setLoading(true)
    try {
      const data = await fetchOrders({
        page: pagination.page,
        pageSize: pagination.pageSize,
        filters,
      })
      setRows(data.items)
      setTotal(data.total)
    } catch (error) {
      message.error(error.message || 'Unable to load orders.')
    } finally {
      setLoading(false)
    }
  }, [filters, message, pagination.page, pagination.pageSize])

  useEffect(() => {
    // oxlint-disable-next-line react-hooks/set-state-in-effect -- Query changes intentionally trigger a remote refresh.
    loadOrders()
  }, [loadOrders])

  const openOrder = useCallback(async (orderId) => {
    setDrawerOpen(true)
    setDrawerLoading(true)
    setSelectedOrder(null)
    try {
      const order = await fetchOrder(orderId)
      setSelectedOrder(order)
      setNextStatus(order.order_status)
    } catch (error) {
      message.error(error.message || 'Unable to load order details.')
      setDrawerOpen(false)
    } finally {
      setDrawerLoading(false)
    }
  }, [message])

  const handleSearch = (values) => {
    setFilters(values)
    setPagination((current) => ({ ...current, page: 1 }))
  }

  const handleReset = () => {
    form.resetFields()
    setFilters({})
    setPagination((current) => ({ ...current, page: 1 }))
  }

  const saveStatus = () => {
    if (!selectedOrder || nextStatus === selectedOrder.order_status) return

    modal.confirm({
      title: 'Confirm status correction',
      content: (
        <span>
          Change order <Text code>{shortId(selectedOrder.order_id)}</Text> from{' '}
          <strong>{selectedOrder.order_status}</strong> to{' '}
          <strong>{nextStatus}</strong>? This demonstration change should be
          verified against the original record first.
        </span>
      ),
      okText: 'Update status',
      okButtonProps: { danger: nextStatus === 'canceled' },
      async onOk() {
        setUpdatingStatus(true)
        try {
          const updatedOrder = await updateOrderStatus(
            selectedOrder.order_id,
            nextStatus,
          )
          setSelectedOrder(updatedOrder)
          message.success('Order status updated and refreshed.')
          await loadOrders()
          onOrderUpdated?.()
        } catch (error) {
          message.error(error.message || 'Status update failed.')
          throw error
        } finally {
          setUpdatingStatus(false)
        }
      },
    })
  }

  const columns = useMemo(
    () => [
      {
        title: 'Order ID',
        dataIndex: 'order_id',
        width: 170,
        render: (value) => <span className="order-id">{shortId(value)}</span>,
      },
      {
        title: 'Customer',
        dataIndex: 'customer_id',
        width: 190,
        render: (value, record) => (
          <div>
            <div className="table-primary">
              {record.customer_city.replace(/\b\w/g, (letter) => letter.toUpperCase())}
              , {record.customer_state}
            </div>
            <div className="table-secondary">{shortId(value)}</div>
          </div>
        ),
      },
      {
        title: 'Purchased',
        dataIndex: 'order_purchase_timestamp',
        width: 145,
        render: (value) => formatDate(value),
      },
      {
        title: 'Status',
        dataIndex: 'order_status',
        width: 125,
        render: (value) => <StatusTag status={value} />,
      },
      {
        title: 'Items',
        dataIndex: 'items_count',
        align: 'center',
        width: 80,
        render: (value) => value ?? '—',
      },
      {
        title: 'Merchandise',
        dataIndex: 'item_value',
        align: 'right',
        width: 125,
        render: (value) => (
          <span className="table-primary">
            {Number.isFinite(value) ? brl.format(value) : 'View details'}
          </span>
        ),
      },
      {
        title: 'Est. delivery',
        dataIndex: 'order_estimated_delivery_date',
        width: 145,
        render: (value) => formatDate(value),
      },
      {
        title: '',
        key: 'actions',
        fixed: 'right',
        width: 92,
        render: (_, record) => (
          <Button
            type="link"
            icon={<EyeOutlined />}
            onClick={(event) => {
              event.stopPropagation()
              openOrder(record.order_id)
            }}
          >
            View
          </Button>
        ),
      },
    ],
    [openOrder],
  )

  const itemColumns = [
    { title: '#', dataIndex: 'order_item_id', width: 55 },
    {
      title: 'Product',
      dataIndex: 'product_id',
      render: (value, record) => (
        <div>
          <div className="order-id">{shortId(value)}</div>
          <div className="table-secondary">{record.category}</div>
        </div>
      ),
    },
    {
      title: 'Seller',
      dataIndex: 'seller_id',
      render: (value) => <span className="order-id">{shortId(value)}</span>,
    },
    {
      title: 'Price',
      dataIndex: 'price',
      align: 'right',
      render: (value) => brl.format(value),
    },
    {
      title: 'Freight',
      dataIndex: 'freight_value',
      align: 'right',
      render: (value) => brl.format(value),
    },
  ]

  const detailTabs = selectedOrder
    ? [
        {
          key: 'items',
          label: `Items (${selectedOrder.items.length})`,
          children: (
            <Table
              size="small"
              rowKey="order_item_id"
              columns={itemColumns}
              dataSource={selectedOrder.items}
              pagination={false}
              scroll={{ x: 680 }}
            />
          ),
        },
        {
          key: 'payments',
          label: `Payments (${selectedOrder.payments.length})`,
          children: (
            <Descriptions
              bordered
              size="small"
              column={1}
              items={selectedOrder.payments.map((payment, index) => ({
                key: index,
                label: `${payment.payment_type.replace('_', ' ')} · ${payment.payment_installments} installment(s)`,
                children: brl.format(payment.payment_value),
              }))}
            />
          ),
        },
        {
          key: 'review',
          label: 'Review',
          children: selectedOrder.review ? (
            <Space orientation="vertical" size={9}>
              <Rate disabled value={selectedOrder.review.review_score} />
              <Text strong>{selectedOrder.review.review_comment_title || 'No title'}</Text>
              <Text>{selectedOrder.review.review_comment_message || 'No written comment.'}</Text>
            </Space>
          ) : (
            <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} description="No review submitted" />
          ),
        },
      ]
    : []

  return (
    <Space orientation="vertical" size={18} style={{ display: 'flex' }}>
      <Card className="surface-card filter-card">
        <Form form={form} layout="vertical" onFinish={handleSearch}>
          <div className="filter-grid">
            <Form.Item name="order_id" label="Order ID">
              <Input allowClear placeholder="Complete 32-character order ID" />
            </Form.Item>
            <Form.Item name="customer_id" label="Unique customer ID">
              <Input allowClear placeholder="Customer unique ID" />
            </Form.Item>
            <Form.Item name="order_status" label="Status">
              <Select allowClear placeholder="All statuses" options={statusOptions} />
            </Form.Item>
            <Form.Item name="date_range" label="Purchase date">
              <RangePicker style={{ width: '100%' }} />
            </Form.Item>
            <div className="filter-actions">
              <Button icon={<ReloadOutlined />} onClick={handleReset}>
                Reset
              </Button>
              <Button type="primary" htmlType="submit" icon={<SearchOutlined />}>
                Search
              </Button>
            </div>
          </div>
        </Form>
      </Card>

      <Card
        className="surface-card"
        title={
          <div className="card-title-wrap">
            <div>
              <div className="card-title">Order records</div>
              <div className="card-subtitle">
                One row per order · merchandise and freight kept separate
              </div>
            </div>
            <Tag>{total} result{total === 1 ? '' : 's'}</Tag>
          </div>
        }
        extra={
          <Button icon={<SyncOutlined />} onClick={loadOrders} loading={loading}>
            Refresh
          </Button>
        }
        styles={{ body: { padding: 0 } }}
      >
        <Table
          className="order-table"
          rowKey="order_id"
          loading={loading}
          columns={columns}
          dataSource={rows}
          scroll={{ x: 1150 }}
          onRow={(record) => ({ onClick: () => openOrder(record.order_id) })}
          pagination={{
            current: pagination.page,
            pageSize: pagination.pageSize,
            total,
            showSizeChanger: true,
            showTotal: (value) => `${value} orders`,
            onChange: (page, pageSize) => setPagination({ page, pageSize }),
          }}
        />
      </Card>

      <Drawer
        open={drawerOpen}
        size="large"
        onClose={() => setDrawerOpen(false)}
        title={
          <div className="drawer-heading">
            <span>Order details</span>
            {selectedOrder && (
              <span className="drawer-order-id">{selectedOrder.order_id}</span>
            )}
          </div>
        }
      >
        {drawerLoading || !selectedOrder ? (
          <Skeleton active paragraph={{ rows: 10 }} />
        ) : (
          <>
            <div className="drawer-summary">
              <Descriptions
                size="small"
                column={{ xs: 1, sm: 2 }}
                items={[
                  { key: 'status', label: 'Status', children: <StatusTag status={selectedOrder.order_status} /> },
                  { key: 'customer', label: 'Customer', children: `${selectedOrder.customer_city}, ${selectedOrder.customer_state}` },
                  { key: 'purchased', label: 'Purchased', children: formatDate(selectedOrder.order_purchase_timestamp, true) },
                  { key: 'approved', label: 'Approved', children: formatDate(selectedOrder.order_approved_at, true) },
                  { key: 'delivered', label: 'Delivered', children: formatDate(selectedOrder.order_delivered_customer_date, true) },
                  { key: 'estimated', label: 'Estimated', children: formatDate(selectedOrder.order_estimated_delivery_date) },
                  { key: 'items', label: 'Merchandise', children: brl.format(selectedOrder.item_value) },
                  { key: 'freight', label: 'Freight', children: brl.format(selectedOrder.freight_value) },
                ]}
              />
            </div>

            <Tabs items={detailTabs} />
            <Divider />

            <div className="status-editor">
              <div className="status-editor-title">Verified status correction</div>
              <Space.Compact style={{ width: '100%' }}>
                <Select
                  style={{ flex: 1 }}
                  value={nextStatus}
                  options={statusOptions}
                  onChange={setNextStatus}
                />
                <Button
                  type="primary"
                  loading={updatingStatus}
                  disabled={nextStatus === selectedOrder.order_status}
                  onClick={saveStatus}
                >
                  Save status
                </Button>
              </Space.Compact>
              <Text type="secondary" style={{ display: 'block', marginTop: 9, fontSize: 12 }}>
                Demo workflow only. The original CSV remains unchanged and the
                database copy should be reset after the demonstration.
              </Text>
            </div>
          </>
        )}
      </Drawer>
    </Space>
  )
}

export default OrdersPage
