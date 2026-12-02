import { useEffect, useMemo, useState } from 'react'
import { Alert, Card, Col, Row, Skeleton, Space, Table, Tag } from 'antd'
import {
  CheckCircleOutlined,
  ClockCircleOutlined,
  DollarOutlined,
  ShoppingCartOutlined,
} from '@ant-design/icons'
import ReactECharts from 'echarts-for-react'
import { fetchAnalytics } from '../services/api'

const brl = new Intl.NumberFormat('en-US', {
  style: 'currency',
  currency: 'BRL',
  maximumFractionDigits: 0,
})
const integer = new Intl.NumberFormat('en-US')

function Metric({ label, value, note, icon }) {
  return (
    <Card className="surface-card analytics-metric">
      <div className="metric-label-row"><span>{label}</span><span>{icon}</span></div>
      <div className="metric-value">{value}</div>
      <div className="metric-note">{note}</div>
    </Card>
  )
}

function AnalyticsPage() {
  const [data, setData] = useState(null)
  const [error, setError] = useState('')

  useEffect(() => {
    let active = true
    fetchAnalytics()
      .then((result) => { if (active) setData(result) })
      .catch((loadError) => { if (active) setError(loadError.response?.data?.detail || loadError.message || 'Unable to load analytics.') })
    return () => { active = false }
  }, [])

  const salesOption = useMemo(() => {
    if (!data) return {}
    const rows = data.monthly_trends.filter((item) => Number(item.total_sales || 0) > 0).slice(-12)
    return {
      grid: { left: 14, right: 18, top: 28, bottom: 10, containLabel: true },
      tooltip: { trigger: 'axis', valueFormatter: (value) => brl.format(value) },
      xAxis: { type: 'category', data: rows.map((item) => item.month), axisTick: { show: false }, axisLabel: { color: '#788a94' } },
      yAxis: { type: 'value', splitLine: { lineStyle: { color: '#edf2f3' } }, axisLabel: { color: '#788a94', formatter: (value) => `R$${Math.round(value / 1000)}k` } },
      series: [{ type: 'bar', data: rows.map((item) => Number(item.total_sales || 0)), itemStyle: { color: '#0f8b8d', borderRadius: [5, 5, 0, 0] }, barMaxWidth: 34 }],
    }
  }, [data])

  const reviewOption = useMemo(() => {
    if (!data) return {}
    return {
      grid: { left: 12, right: 20, top: 20, bottom: 8, containLabel: true },
      tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
      xAxis: { type: 'value', splitLine: { lineStyle: { color: '#edf2f3' } }, axisLabel: { color: '#788a94' } },
      yAxis: { type: 'category', data: data.review_distribution.map((item) => `${item.review_score} stars`), axisTick: { show: false }, axisLabel: { color: '#60737d' } },
      series: [{ type: 'bar', data: data.review_distribution.map((item) => item.count), itemStyle: { color: '#3f78a8', borderRadius: [0, 5, 5, 0] }, barMaxWidth: 22 }],
    }
  }, [data])

  if (error) return <Alert type="error" showIcon message={error} />
  if (!data) return <Skeleton active paragraph={{ rows: 14 }} />

  const merchandise = data.monthly_trends.reduce((sum, item) => sum + Number(item.total_sales || 0), 0)
  const sellerColumns = [
    { title: 'Seller', dataIndex: 'seller_id', render: (value) => <span className="order-id">{value}</span> },
    { title: 'Location', render: (_, row) => `${row.seller_city}, ${row.seller_state}` },
    { title: 'Orders', dataIndex: 'total_orders', align: 'right', render: (value) => integer.format(value) },
    { title: 'Sales', dataIndex: 'total_sales', align: 'right', render: (value) => brl.format(Number(value || 0)) },
  ]
  const paymentColumns = [
    { title: 'Method', dataIndex: 'payment_type', render: (value) => <Tag>{value.replaceAll('_', ' ')}</Tag> },
    { title: 'Transactions', dataIndex: 'usage_count', align: 'right', render: (value) => integer.format(value) },
    { title: 'Amount', dataIndex: 'total_amount', align: 'right', render: (value) => brl.format(Number(value || 0)) },
  ]

  return (
    <Space orientation="vertical" size={18} style={{ display: 'flex' }}>
      <Row gutter={[18, 18]}>
        <Col xs={24} sm={12} xl={6}><Metric label="Merchandise value" value={brl.format(merchandise)} note="Excludes freight" icon={<DollarOutlined />} /></Col>
        <Col xs={24} sm={12} xl={6}><Metric label="Delivered orders" value={integer.format(data.delivery.total_delivered)} note="Completed fulfillment" icon={<ShoppingCartOutlined />} /></Col>
        <Col xs={24} sm={12} xl={6}><Metric label="On-time delivery" value={`${data.delivery.on_time_delivery_rate}%`} note={`${integer.format(data.delivery.late_order_count)} late orders`} icon={<CheckCircleOutlined />} /></Col>
        <Col xs={24} sm={12} xl={6}><Metric label="Avg. fulfillment" value={`${data.delivery.avg_fulfillment_days} days`} note={`${data.delivery.avg_delay_days} avg. late delay`} icon={<ClockCircleOutlined />} /></Col>
      </Row>

      <Row gutter={[18, 18]}>
        <Col xs={24} xl={15}><Card className="surface-card" title={<div><div className="card-title">Monthly sales trajectory</div><div className="card-subtitle">Latest 12 active months</div></div>}><ReactECharts option={salesOption} style={{ height: 330 }} /></Card></Col>
        <Col xs={24} xl={9}><Card className="surface-card" title={<div><div className="card-title">Review distribution</div><div className="card-subtitle">All imported reviews</div></div>}><ReactECharts option={reviewOption} style={{ height: 330 }} /></Card></Col>
      </Row>

      <Row gutter={[18, 18]}>
        <Col xs={24} xl={14}><Card className="surface-card" title={<div><div className="card-title">Top sellers</div><div className="card-subtitle">Delivered-order merchandise value</div></div>}><Table rowKey="seller_id" columns={sellerColumns} dataSource={data.top_sellers} pagination={false} scroll={{ x: 620 }} size="small" /></Card></Col>
        <Col xs={24} xl={10}><Card className="surface-card" title={<div><div className="card-title">Payment mix</div><div className="card-subtitle">Usage and processed amount</div></div>}><Table rowKey="payment_type" columns={paymentColumns} dataSource={data.payment_methods} pagination={false} scroll={{ x: 460 }} size="small" /></Card></Col>
      </Row>
    </Space>
  )
}

export default AnalyticsPage
