import { useEffect, useMemo, useState } from 'react'
import {
  App as AntApp,
  Avatar,
  Badge,
  Breadcrumb,
  Button,
  ConfigProvider,
  Layout,
  Menu,
  Space,
  Tag,
  Typography,
} from 'antd'
import {
  AppstoreOutlined,
  BarChartOutlined,
  BellOutlined,
  DatabaseOutlined,
  MenuFoldOutlined,
  MenuUnfoldOutlined,
  ProductOutlined,
  ShoppingCartOutlined,
  TeamOutlined,
  UserOutlined,
} from '@ant-design/icons'
import DashboardPage from './components/DashboardPage'
import OrdersPage from './components/OrdersPage'
import CustomersPage from './components/CustomersPage'
import ProductsPage from './components/ProductsPage'
import SellersPage from './components/SellersPage'
import AnalyticsPage from './components/AnalyticsPage'
import { isMockMode } from './services/api'
import './App.css'

const { Header, Sider, Content } = Layout
const { Text, Title } = Typography

const menuItems = [
  { key: 'dashboard', icon: <AppstoreOutlined />, label: 'Overview' },
  { key: 'orders', icon: <ShoppingCartOutlined />, label: 'Orders' },
  { key: 'customers', icon: <TeamOutlined />, label: 'Customers' },
  { key: 'products', icon: <ProductOutlined />, label: 'Products' },
  { key: 'sellers', icon: <UserOutlined />, label: 'Sellers' },
  { type: 'divider' },
  { key: 'analytics', icon: <BarChartOutlined />, label: 'Analytics' },
]

const pageMeta = {
  dashboard: {
    title: 'Operations Overview',
    subtitle: 'Monitor orders, revenue and fulfillment performance.',
  },
  orders: {
    title: 'Order Management',
    subtitle: 'Search orders, inspect details and correct verified statuses.',
  },
  customers: {
    title: 'Customer Directory',
    subtitle: 'Find customer records and related order activity.',
  },
  products: {
    title: 'Product Catalog',
    subtitle: 'Explore product categories and physical attributes.',
  },
  sellers: {
    title: 'Seller Directory',
    subtitle: 'Review seller profiles and geographic distribution.',
  },
  analytics: {
    title: 'Business Analytics',
    subtitle: 'Sales, seller and fulfillment analysis in one workspace.',
  },
}

function Workspace() {
  const [selectedPage, setSelectedPage] = useState('dashboard')
  const [collapsed, setCollapsed] = useState(false)
  const [refreshKey, setRefreshKey] = useState(0)

  useEffect(() => {
    const handleResize = () => setCollapsed(window.innerWidth < 1040)
    handleResize()
    window.addEventListener('resize', handleResize)
    return () => window.removeEventListener('resize', handleResize)
  }, [])

  const activeMeta = pageMeta[selectedPage]

  const page = useMemo(() => {
    if (selectedPage === 'dashboard') {
      return <DashboardPage key={refreshKey} onNavigate={setSelectedPage} />
    }

    if (selectedPage === 'orders') {
      return (
        <OrdersPage
          onOrderUpdated={() => setRefreshKey((value) => value + 1)}
        />
      )
    }

    if (selectedPage === 'customers') return <CustomersPage />
    if (selectedPage === 'products') return <ProductsPage />
    if (selectedPage === 'sellers') return <SellersPage />
    return <AnalyticsPage />
  }, [refreshKey, selectedPage])

  return (
    <Layout className="app-shell">
      <Sider
        className="app-sider"
        width={248}
        collapsedWidth={76}
        collapsed={collapsed}
        trigger={null}
      >
        <div className={`brand ${collapsed ? 'brand-collapsed' : ''}`}>
          <div className="brand-mark">
            <DatabaseOutlined />
          </div>
          {!collapsed && (
            <div>
              <div className="brand-name">Olist Ops</div>
              <div className="brand-caption">Control Center</div>
            </div>
          )}
        </div>

        <div className="workspace-label">{!collapsed && 'WORKSPACE'}</div>
        <Menu
          className="main-menu"
          theme="dark"
          mode="inline"
          selectedKeys={[selectedPage]}
          items={menuItems}
          onClick={({ key }) => setSelectedPage(key)}
        />

        {!collapsed && (
          <div className="sider-status">
            <div className="sider-status-title">
              <Badge status={isMockMode ? 'warning' : 'success'} />
              {isMockMode ? 'Mock API active' : 'Backend connected'}
            </div>
            <Text className="sider-status-copy">
              {isMockMode
                ? 'Ready to switch when the backend contract is available.'
                : 'Live data is being loaded from the configured API.'}
            </Text>
          </div>
        )}
      </Sider>

      <Layout className="main-layout">
        <Header className="app-header">
          <div className="header-left">
            <Button
              type="text"
              className="collapse-button"
              aria-label={collapsed ? 'Expand navigation' : 'Collapse navigation'}
              icon={collapsed ? <MenuUnfoldOutlined /> : <MenuFoldOutlined />}
              onClick={() => setCollapsed((value) => !value)}
            />
            <Breadcrumb
              items={[
                { title: 'Olist Operations' },
                { title: activeMeta.title },
              ]}
            />
          </div>

          <Space size={18}>
            <Tag color={isMockMode ? 'gold' : 'green'}>
              {isMockMode ? 'DEMO DATA' : 'LIVE API'}
            </Tag>
            <Badge dot>
              <Button type="text" icon={<BellOutlined />} aria-label="Notifications" />
            </Badge>
            <Avatar className="operator-avatar">OP</Avatar>
          </Space>
        </Header>

        <Content className="app-content">
          <div className="page-heading">
            <div>
              <Title level={2}>{activeMeta.title}</Title>
              <Text type="secondary">{activeMeta.subtitle}</Text>
            </div>
            <div className="data-freshness">
              <span className="freshness-dot" />
              Dataset snapshot · Olist historical records
            </div>
          </div>
          {page}
        </Content>
      </Layout>
    </Layout>
  )
}

function App() {
  return (
    <ConfigProvider
      theme={{
        token: {
          colorPrimary: '#0f8b8d',
          colorInfo: '#0f8b8d',
          colorSuccess: '#2f9e67',
          colorWarning: '#d08a29',
          colorError: '#d05a4e',
          borderRadius: 10,
          fontFamily:
            "Inter, ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif",
        },
        components: {
          Layout: { headerBg: '#ffffff', siderBg: '#102a38' },
          Menu: {
            darkItemBg: '#102a38',
            darkItemSelectedBg: '#17495a',
            darkItemHoverBg: '#153d4d',
          },
          Table: { headerBg: '#f4f7f8', headerColor: '#425466' },
        },
      }}
    >
      <AntApp>
        <Workspace />
      </AntApp>
    </ConfigProvider>
  )
}

export default App
