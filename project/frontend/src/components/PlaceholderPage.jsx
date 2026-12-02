import { Button, Card, Tag } from 'antd'
import {
  BarChartOutlined,
  ProductOutlined,
  TeamOutlined,
  UserOutlined,
} from '@ant-design/icons'

const definitions = {
  customers: {
    icon: <TeamOutlined />,
    title: 'Customer directory is prepared',
    endpoint: 'GET /api/customers',
    copy: 'This page will support customer ID, unique customer ID, state and city filters, plus the distinct related-order count required by Q03.',
  },
  products: {
    icon: <ProductOutlined />,
    title: 'Product catalog is prepared',
    endpoint: 'GET /api/products',
    copy: 'This page will expose product ID, translated category, weight and dimensions while preserving products with missing category translations, as required by Q05.',
  },
  sellers: {
    icon: <UserOutlined />,
    title: 'Seller directory is prepared',
    endpoint: 'GET /api/sellers',
    copy: 'This page will support seller ID, state and city filters and will later link into seller-performance results for Q04 and Q09.',
  },
  analytics: {
    icon: <BarChartOutlined />,
    title: 'Analytics workspace is prepared',
    endpoint: 'GET /api/analytics/*',
    copy: 'Sales summary (Q06), seller performance (Q09) and fulfillment performance (Q11) will be connected as soon as Member D supplies the SQL and Member B exposes the endpoints.',
  },
}

function PlaceholderPage({ type }) {
  const definition = definitions[type]

  return (
    <Card className="surface-card placeholder-card">
      <div>
        <div className="placeholder-icon">{definition.icon}</div>
        <Tag color="cyan">NEXT INTEGRATION</Tag>
        <h3>{definition.title}</h3>
        <p>{definition.copy}</p>
        <Button disabled>{definition.endpoint}</Button>
      </div>
    </Card>
  )
}

export default PlaceholderPage
