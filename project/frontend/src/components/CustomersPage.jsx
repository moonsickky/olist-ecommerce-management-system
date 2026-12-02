import { useEffect, useState } from 'react'
import {
  Alert,
  Button,
  Card,
  Descriptions,
  Drawer,
  Form,
  Input,
  Select,
  Space,
  Table,
  Tag,
} from 'antd'
import { ReloadOutlined, SearchOutlined } from '@ant-design/icons'
import dayjs from 'dayjs'
import { fetchCustomerOrders, fetchCustomers } from '../services/api'

const states = [
  'AC', 'AL', 'AM', 'AP', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MG', 'MS',
  'MT', 'PA', 'PB', 'PE', 'PI', 'PR', 'RJ', 'RN', 'RO', 'RR', 'RS', 'SC',
  'SE', 'SP', 'TO',
].map((value) => ({ value, label: value }))

const formatDate = (value) => (value ? dayjs(value).format('DD MMM YYYY') : '—')

function CustomersPage() {
  const [form] = Form.useForm()
  const [rows, setRows] = useState([])
  const [filters, setFilters] = useState({})
  const [pagination, setPagination] = useState({ current: 1, pageSize: 10, total: 0 })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [selected, setSelected] = useState(null)
  const [history, setHistory] = useState(null)
  const [historyLoading, setHistoryLoading] = useState(false)

  const load = async (page, pageSize, nextFilters = filters) => {
    setLoading(true)
    setError('')
    try {
      const result = await fetchCustomers({ page, pageSize, filters: nextFilters })
      setRows(result.items)
      setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
    } catch (loadError) {
      setError(loadError.response?.data?.detail || loadError.message || 'Unable to load customers.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    let active = true
    fetchCustomers({ page: 1, pageSize: 10, filters: {} })
      .then((result) => {
        if (!active) return
        setRows(result.items)
        setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
      })
      .catch((loadError) => {
        if (active) setError(loadError.response?.data?.detail || loadError.message || 'Unable to load customers.')
      })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [])

  const search = (values) => {
    const nextFilters = {
      search: values.search?.trim(),
      state: values.state,
      city: values.city?.trim(),
    }
    setFilters(nextFilters)
    load(1, pagination.pageSize, nextFilters)
  }

  const reset = () => {
    form.resetFields()
    setFilters({})
    load(1, pagination.pageSize, {})
  }

  const openHistory = async (record) => {
    setSelected(record)
    setHistory(null)
    setHistoryLoading(true)
    try {
      setHistory(await fetchCustomerOrders(record.customer_unique_id))
    } catch (loadError) {
      setError(loadError.response?.data?.detail || loadError.message || 'Unable to load order history.')
    } finally {
      setHistoryLoading(false)
    }
  }

  const columns = [
    {
      title: 'Unique customer ID',
      dataIndex: 'customer_unique_id',
      render: (value) => <span className="order-id">{value}</span>,
    },
    {
      title: 'Customer record',
      dataIndex: 'customer_id',
      responsive: ['xl'],
      render: (value) => <span className="directory-secondary-id">{value}</span>,
    },
    {
      title: 'Location',
      render: (_, record) => (
        <div><div className="table-primary">{record.customer_city}</div><div className="table-secondary">{record.customer_state}</div></div>
      ),
    },
    { title: 'Related orders', dataIndex: 'order_count', align: 'right' },
    {
      title: 'Latest purchase',
      dataIndex: 'latest_purchase',
      render: formatDate,
      responsive: ['lg'],
    },
    {
      title: '',
      width: 118,
      render: (_, record) => <Button type="link" onClick={() => openHistory(record)}>View orders</Button>,
    },
  ]

  const historyColumns = [
    { title: 'Order ID', dataIndex: 'order_id', render: (value) => <span className="order-id">{value}</span> },
    { title: 'Status', dataIndex: 'order_status', render: (value) => <Tag>{value}</Tag> },
    { title: 'Purchased', dataIndex: 'order_purchase_timestamp', render: formatDate },
    { title: 'Delivered', dataIndex: 'order_delivered_customer_date', render: formatDate },
  ]

  return (
    <Space orientation="vertical" size={18} style={{ display: 'flex' }}>
      {error && <Alert type="error" showIcon closable message={error} onClose={() => setError('')} />}
      <Card className="surface-card filter-card">
        <Form form={form} layout="vertical" onFinish={search}>
          <div className="directory-filter-grid">
            <Form.Item name="search" label="Customer or unique ID"><Input allowClear placeholder="Full or partial ID" /></Form.Item>
            <Form.Item name="state" label="State"><Select allowClear showSearch placeholder="All states" options={states} /></Form.Item>
            <Form.Item name="city" label="City"><Input allowClear placeholder="e.g. sao paulo" /></Form.Item>
            <div className="filter-actions">
              <Button icon={<ReloadOutlined />} onClick={reset}>Reset</Button>
              <Button type="primary" htmlType="submit" icon={<SearchOutlined />}>Search</Button>
            </div>
          </div>
        </Form>
      </Card>

      <Card
        className="surface-card"
        title={<div><div className="card-title">Customer records</div><div className="card-subtitle">One row per imported customer record · orders grouped by unique customer</div></div>}
      >
        <Table
          className="directory-table"
          rowKey="customer_id"
          columns={columns}
          dataSource={rows}
          loading={loading}
          scroll={{ x: 850 }}
          pagination={{ ...pagination, showSizeChanger: true, showTotal: (total) => `${total.toLocaleString()} customers` }}
          onChange={(next) => load(next.current, next.pageSize)}
        />
      </Card>

      <Drawer
        open={Boolean(selected)}
        onClose={() => setSelected(null)}
        title={<div className="drawer-heading"><span>Customer order history</span><span className="drawer-order-id">{selected?.customer_unique_id}</span></div>}
        size="large"
      >
        {selected && (
          <Descriptions className="drawer-summary" column={2} size="small">
            <Descriptions.Item label="City">{selected.customer_city}</Descriptions.Item>
            <Descriptions.Item label="State">{selected.customer_state}</Descriptions.Item>
            <Descriptions.Item label="Related orders">{selected.order_count}</Descriptions.Item>
            <Descriptions.Item label="Latest purchase">{formatDate(selected.latest_purchase)}</Descriptions.Item>
          </Descriptions>
        )}
        <Table
          rowKey="order_id"
          columns={historyColumns}
          dataSource={history?.data || []}
          loading={historyLoading}
          pagination={false}
          scroll={{ x: 650 }}
          locale={{ emptyText: 'No related orders' }}
        />
      </Drawer>
    </Space>
  )
}

export default CustomersPage
