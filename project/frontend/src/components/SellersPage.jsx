import { useEffect, useState } from 'react'
import {
  Alert,
  Button,
  Card,
  Descriptions,
  Drawer,
  Form,
  Input,
  InputNumber,
  Select,
  Space,
  Table,
} from 'antd'
import { ReloadOutlined, SearchOutlined } from '@ant-design/icons'
import { fetchSellers } from '../services/api'

const states = [
  'AC', 'AL', 'AM', 'AP', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MG', 'MS',
  'MT', 'PA', 'PB', 'PE', 'PI', 'PR', 'RJ', 'RN', 'RO', 'RR', 'RS', 'SC',
  'SE', 'SP', 'TO',
].map((value) => ({ value, label: value }))

const brl = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'BRL' })
const integer = new Intl.NumberFormat('en-US')

function SellersPage() {
  const [form] = Form.useForm()
  const [rows, setRows] = useState([])
  const [filters, setFilters] = useState({})
  const [pagination, setPagination] = useState({ current: 1, pageSize: 10, total: 0 })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [selected, setSelected] = useState(null)

  const load = async (page, pageSize, nextFilters = filters) => {
    setLoading(true)
    setError('')
    try {
      const result = await fetchSellers({ page, pageSize, filters: nextFilters })
      setRows(result.items)
      setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
    } catch (loadError) {
      setError(loadError.response?.data?.detail || loadError.message || 'Unable to load sellers.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    let active = true
    fetchSellers({ page: 1, pageSize: 10, filters: {} })
      .then((result) => {
        if (!active) return
        setRows(result.items)
        setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
      })
      .catch((loadError) => {
        if (active) setError(loadError.response?.data?.detail || loadError.message || 'Unable to load sellers.')
      })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [])

  const search = (values) => {
    const nextFilters = {
      search: values.search?.trim(),
      state: values.state,
      city: values.city?.trim(),
      min_orders: values.min_orders || 0,
    }
    setFilters(nextFilters)
    load(1, pagination.pageSize, nextFilters)
  }

  const reset = () => {
    form.resetFields()
    setFilters({})
    load(1, pagination.pageSize, {})
  }

  const columns = [
    { title: 'Seller ID', dataIndex: 'seller_id', render: (value) => <span className="order-id">{value}</span> },
    { title: 'Location', render: (_, record) => <div><div className="table-primary">{record.seller_city}</div><div className="table-secondary">{record.seller_state}</div></div> },
    { title: 'Delivered orders', dataIndex: 'total_orders', align: 'right', render: (value) => integer.format(value) },
    { title: 'Merchandise value', dataIndex: 'total_sales', align: 'right', render: (value) => brl.format(Number(value || 0)) },
    { title: 'Avg. review', dataIndex: 'avg_review_score', align: 'right', responsive: ['lg'], render: (value) => value == null ? '—' : `${Number(value).toFixed(2)} / 5` },
    { title: '', width: 90, render: (_, record) => <Button type="link" onClick={() => setSelected(record)}>Inspect</Button> },
  ]

  return (
    <Space orientation="vertical" size={18} style={{ display: 'flex' }}>
      {error && <Alert type="error" showIcon closable message={error} onClose={() => setError('')} />}
      <Card className="surface-card filter-card">
        <Form form={form} layout="vertical" onFinish={search} initialValues={{ min_orders: 0 }}>
          <div className="seller-filter-grid">
            <Form.Item name="search" label="Seller ID"><Input allowClear placeholder="Full or partial ID" /></Form.Item>
            <Form.Item name="state" label="State"><Select allowClear showSearch placeholder="All states" options={states} /></Form.Item>
            <Form.Item name="city" label="City"><Input allowClear placeholder="e.g. sao paulo" /></Form.Item>
            <Form.Item name="min_orders" label="Minimum delivered orders"><InputNumber min={0} style={{ width: '100%' }} /></Form.Item>
            <div className="filter-actions">
              <Button icon={<ReloadOutlined />} onClick={reset}>Reset</Button>
              <Button type="primary" htmlType="submit" icon={<SearchOutlined />}>Search</Button>
            </div>
          </div>
        </Form>
      </Card>

      <Card className="surface-card" title={<div><div className="card-title">Seller performance</div><div className="card-subtitle">Delivered orders only · ranked by merchandise value</div></div>}>
        <Table
          className="directory-table"
          rowKey="seller_id"
          columns={columns}
          dataSource={rows}
          loading={loading}
          scroll={{ x: 860 }}
          pagination={{ ...pagination, showSizeChanger: true, showTotal: (total) => `${total.toLocaleString()} sellers` }}
          onChange={(next) => load(next.current, next.pageSize)}
        />
      </Card>

      <Drawer open={Boolean(selected)} onClose={() => setSelected(null)} title="Seller performance details" size="large">
        {selected && (
          <Descriptions bordered column={2} size="small">
            <Descriptions.Item label="Seller ID" span={2}><span className="order-id">{selected.seller_id}</span></Descriptions.Item>
            <Descriptions.Item label="City">{selected.seller_city}</Descriptions.Item>
            <Descriptions.Item label="State">{selected.seller_state}</Descriptions.Item>
            <Descriptions.Item label="Delivered orders">{integer.format(selected.total_orders)}</Descriptions.Item>
            <Descriptions.Item label="Merchandise value">{brl.format(Number(selected.total_sales || 0))}</Descriptions.Item>
            <Descriptions.Item label="Average review">{selected.avg_review_score == null ? '—' : `${Number(selected.avg_review_score).toFixed(2)} / 5`}</Descriptions.Item>
          </Descriptions>
        )}
      </Drawer>
    </Space>
  )
}

export default SellersPage
