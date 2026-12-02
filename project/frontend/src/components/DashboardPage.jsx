import { useEffect, useMemo, useState } from 'react'
import { Button, Card, Col, Row, Skeleton, Space, Tag } from 'antd'
import {
  ArrowRightOutlined,
  CheckCircleOutlined,
  DollarOutlined,
  ShopOutlined,
  ShoppingCartOutlined,
} from '@ant-design/icons'
import ReactECharts from 'echarts-for-react'
import { fetchDashboardSummary } from '../services/api'

const brl = new Intl.NumberFormat('en-US', {
  style: 'currency',
  currency: 'BRL',
  maximumFractionDigits: 0,
})

const integer = new Intl.NumberFormat('en-US')

function MetricCard({ label, value, note, icon }) {
  return (
    <Card className="surface-card metric-card">
      <div style={{ display: 'flex', justifyContent: 'space-between' }}>
        <div className="metric-label">{label}</div>
        <div style={{ color: '#0f8b8d', fontSize: 18 }}>{icon}</div>
      </div>
      <div className="metric-value">{value}</div>
      <div className="metric-note">
        <span className="metric-trend">Validated</span>
        {note}
      </div>
    </Card>
  )
}

function DashboardPage({ onNavigate }) {
  const [summary, setSummary] = useState(null)

  useEffect(() => {
    let active = true
    fetchDashboardSummary().then((data) => {
      if (active) setSummary(data)
    })
    return () => {
      active = false
    }
  }, [])

  const salesOption = useMemo(() => {
    if (!summary) return {}
    return {
      grid: { left: 12, right: 20, top: 28, bottom: 10, containLabel: true },
      tooltip: {
        trigger: 'axis',
        valueFormatter: (value) => brl.format(value),
      },
      xAxis: {
        type: 'category',
        data: summary.monthly_sales.map((item) => item.month),
        axisLine: { lineStyle: { color: '#dbe5e8' } },
        axisTick: { show: false },
        axisLabel: { color: '#788a94' },
      },
      yAxis: {
        type: 'value',
        splitLine: { lineStyle: { color: '#edf2f3' } },
        axisLabel: {
          color: '#788a94',
          formatter: (value) => `R$${Math.round(value / 1000)}k`,
        },
      },
      series: [
        {
          name: 'Merchandise value',
          type: 'line',
          smooth: true,
          symbolSize: 8,
          data: summary.monthly_sales.map((item) => item.revenue),
          lineStyle: { width: 3, color: '#0f8b8d' },
          itemStyle: { color: '#0f8b8d', borderWidth: 3, borderColor: '#fff' },
          areaStyle: {
            color: {
              type: 'linear',
              x: 0,
              y: 0,
              x2: 0,
              y2: 1,
              colorStops: [
                { offset: 0, color: 'rgba(15, 139, 141, 0.28)' },
                { offset: 1, color: 'rgba(15, 139, 141, 0.01)' },
              ],
            },
          },
        },
      ],
    }
  }, [summary])

  const statusOption = useMemo(() => {
    if (!summary) return {}
    return {
      tooltip: { trigger: 'item' },
      legend: {
        orient: 'vertical',
        right: 0,
        top: 'middle',
        icon: 'circle',
        textStyle: { color: '#60737d' },
      },
      series: [
        {
          type: 'pie',
          radius: ['56%', '78%'],
          center: ['34%', '50%'],
          label: { show: false },
          itemStyle: { borderColor: '#fff', borderWidth: 4 },
          color: ['#0f8b8d', '#3f78a8', '#d05a4e', '#c9d5d9'],
          data: summary.status_breakdown.map((item) => ({
            name: item.status,
            value: item.value,
          })),
        },
      ],
    }
  }, [summary])

  if (!summary) {
    return <Skeleton active paragraph={{ rows: 10 }} />
  }

  return (
    <Space orientation="vertical" size={20} style={{ display: 'flex' }}>
      <Row gutter={[18, 18]}>
        <Col xs={24} sm={12} xl={6}>
          <MetricCard
            label="Total orders"
            value={integer.format(summary.total_orders)}
            note="orders imported"
            icon={<ShoppingCartOutlined />}
          />
        </Col>
        <Col xs={24} sm={12} xl={6}>
          <MetricCard
            label="Merchandise value"
            value={brl.format(summary.merchandise_value)}
            note="excludes freight"
            icon={<DollarOutlined />}
          />
        </Col>
        <Col xs={24} sm={12} xl={6}>
          <MetricCard
            label="Active sellers"
            value={integer.format(summary.active_sellers)}
            note="seller records"
            icon={<ShopOutlined />}
          />
        </Col>
        <Col xs={24} sm={12} xl={6}>
          <MetricCard
            label="On-time delivery"
            value={`${summary.on_time_rate}%`}
            note="of delivered orders"
            icon={<CheckCircleOutlined />}
          />
        </Col>
      </Row>

      <Row gutter={[18, 18]}>
        <Col xs={24} xl={15}>
          <Card
            className="surface-card"
            title={
              <div className="card-title-wrap">
                <div>
                  <div className="card-title">Sales trajectory</div>
                  <div className="card-subtitle">Merchandise value by month</div>
                </div>
                <Tag color="cyan">Q06</Tag>
              </div>
            }
          >
            <ReactECharts option={salesOption} style={{ height: 310 }} />
          </Card>
        </Col>
        <Col xs={24} xl={9}>
          <Card
            className="surface-card"
            title={
              <div className="card-title-wrap">
                <div>
                  <div className="card-title">Order status</div>
                  <div className="card-subtitle">Full dataset distribution</div>
                </div>
                <Tag>Snapshot</Tag>
              </div>
            }
          >
            <ReactECharts option={statusOption} style={{ height: 310 }} />
          </Card>
        </Col>
      </Row>

      <Card className="surface-card">
        <div className="card-title-wrap">
          <div>
            <div className="card-title">Continue with order operations</div>
            <div className="card-subtitle">
              Search the imported dataset, inspect related records and test the
              verified status-correction workflow.
            </div>
          </div>
          <Button
            type="primary"
            icon={<ArrowRightOutlined />}
            onClick={() => onNavigate('orders')}
          >
            Open orders
          </Button>
        </div>
      </Card>
    </Space>
  )
}

export default DashboardPage
