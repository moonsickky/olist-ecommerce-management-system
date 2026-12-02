import { useEffect, useMemo, useState } from 'react'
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
import { fetchProductCategories, fetchProducts } from '../services/api'

const brl = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'BRL' })
const number = new Intl.NumberFormat('en-US')

function ProductsPage() {
  const [form] = Form.useForm()
  const [rows, setRows] = useState([])
  const [categories, setCategories] = useState([])
  const [filters, setFilters] = useState({})
  const [pagination, setPagination] = useState({ current: 1, pageSize: 10, total: 0 })
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [selected, setSelected] = useState(null)

  const categoryOptions = useMemo(
    () => categories.map((item) => ({
      value: item.category_name,
      label: `${item.category_name_english} (${number.format(item.product_count)})`,
    })),
    [categories],
  )

  const load = async (page, pageSize, nextFilters = filters) => {
    setLoading(true)
    setError('')
    try {
      const result = await fetchProducts({ page, pageSize, filters: nextFilters })
      setRows(result.items)
      setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
    } catch (loadError) {
      setError(loadError.response?.data?.detail || loadError.message || 'Unable to load products.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    let active = true
    Promise.all([
      fetchProducts({ page: 1, pageSize: 10, filters: {} }),
      fetchProductCategories(),
    ])
      .then(([result, categoryRows]) => {
        if (!active) return
        setRows(result.items)
        setPagination({ current: result.page, pageSize: result.page_size, total: result.total })
        setCategories(categoryRows)
      })
      .catch((loadError) => {
        if (active) setError(loadError.response?.data?.detail || loadError.message || 'Unable to load products.')
      })
      .finally(() => { if (active) setLoading(false) })
    return () => { active = false }
  }, [])

  const search = (values) => {
    const nextFilters = { search: values.search?.trim(), category: values.category }
    setFilters(nextFilters)
    load(1, pagination.pageSize, nextFilters)
  }

  const reset = () => {
    form.resetFields()
    setFilters({})
    load(1, pagination.pageSize, {})
  }

  const columns = [
    { title: 'Product ID', dataIndex: 'product_id', render: (value) => <span className="order-id">{value}</span> },
    {
      title: 'Category',
      render: (_, record) => record.category_english === 'unknown'
        ? <Tag color="gold">Translation missing</Tag>
        : <div><div className="table-primary">{record.category_english}</div><div className="table-secondary">{record.product_category_name}</div></div>,
    },
    { title: 'Orders', dataIndex: 'order_count', align: 'right' },
    { title: 'Sales', dataIndex: 'total_sales', align: 'right', render: (value) => brl.format(Number(value || 0)) },
    { title: 'Weight', dataIndex: 'product_weight_g', align: 'right', responsive: ['lg'], render: (value) => value == null ? '—' : `${number.format(value)} g` },
    { title: '', width: 90, render: (_, record) => <Button type="link" onClick={() => setSelected(record)}>Details</Button> },
  ]

  return (
    <Space orientation="vertical" size={18} style={{ display: 'flex' }}>
      {error && <Alert type="error" showIcon closable message={error} onClose={() => setError('')} />}
      <Card className="surface-card filter-card">
        <Form form={form} layout="vertical" onFinish={search}>
          <div className="product-filter-grid">
            <Form.Item name="search" label="Product ID"><Input allowClear placeholder="Full or partial ID" /></Form.Item>
            <Form.Item name="category" label="Category"><Select allowClear showSearch optionFilterProp="label" placeholder="All categories" options={categoryOptions} /></Form.Item>
            <div className="filter-actions">
              <Button icon={<ReloadOutlined />} onClick={reset}>Reset</Button>
              <Button type="primary" htmlType="submit" icon={<SearchOutlined />}>Search</Button>
            </div>
          </div>
        </Form>
      </Card>

      <Card className="surface-card" title={<div><div className="card-title">Product catalog</div><div className="card-subtitle">Translated categories, physical attributes and observed sales</div></div>}>
        <Table
          className="directory-table"
          rowKey="product_id"
          columns={columns}
          dataSource={rows}
          loading={loading}
          scroll={{ x: 820 }}
          pagination={{ ...pagination, showSizeChanger: true, showTotal: (total) => `${total.toLocaleString()} products` }}
          onChange={(next) => load(next.current, next.pageSize)}
        />
      </Card>

      <Drawer open={Boolean(selected)} onClose={() => setSelected(null)} title="Product details" size="large">
        {selected && (
          <Descriptions bordered column={2} size="small">
            <Descriptions.Item label="Product ID" span={2}><span className="order-id">{selected.product_id}</span></Descriptions.Item>
            <Descriptions.Item label="English category">{selected.category_english}</Descriptions.Item>
            <Descriptions.Item label="Source category">{selected.product_category_name || '—'}</Descriptions.Item>
            <Descriptions.Item label="Photos">{selected.product_photos_qty ?? '—'}</Descriptions.Item>
            <Descriptions.Item label="Weight">{selected.product_weight_g == null ? '—' : `${selected.product_weight_g} g`}</Descriptions.Item>
            <Descriptions.Item label="Dimensions" span={2}>{[selected.product_length_cm, selected.product_width_cm, selected.product_height_cm].every((value) => value != null) ? `${selected.product_length_cm} × ${selected.product_width_cm} × ${selected.product_height_cm} cm` : '—'}</Descriptions.Item>
            <Descriptions.Item label="Distinct orders">{selected.order_count}</Descriptions.Item>
            <Descriptions.Item label="Merchandise sales">{brl.format(Number(selected.total_sales || 0))}</Descriptions.Item>
          </Descriptions>
        )}
      </Drawer>
    </Space>
  )
}

export default ProductsPage
