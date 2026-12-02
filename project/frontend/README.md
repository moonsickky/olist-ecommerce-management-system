# Olist Operations Frontend

English operations dashboard for the DSC5003 Olist order and fulfillment management project.

## Stack

- React 19 + Vite
- Ant Design
- Axios
- ECharts
- Day.js

## Run with the integrated backend

Start FastAPI from the project root first:

```powershell
python -m uvicorn database.app:app --reload --host 127.0.0.1 --port 8000
```

Then start the frontend:

```powershell
cd frontend
pnpm install
pnpm dev
```

Open `http://localhost:5173/`. Vite proxies `/api` to FastAPI, so the backend does not need a CORS change for local development.

## Environment

The integrated development configuration uses the live backend by default:

```text
VITE_USE_MOCK_API=false
VITE_API_BASE_URL=/api
VITE_DEV_API_TARGET=http://127.0.0.1:8000
```

If FastAPI runs on another machine, copy `.env.example` to `.env.local` and change `VITE_DEV_API_TARGET`.

Mock mode remains available for isolated UI work by setting `VITE_USE_MOCK_API=true`.

## Frontend adapter

`src/services/api.js` preserves Member B's API contract and adapts it for the UI:

- `page_size` → `per_page`
- `order_status` → `status`
- `date_from/date_to` → `start_date/end_date`
- backend `data/per_page` → frontend `items/page_size`
- nested detail response → one normalized order object
- complete order ID → direct detail lookup
- Dashboard → combines order count, monthly trends and delivery analysis
- Customers, products and sellers → server-side filtered and paginated live directories
- Analytics → combines sales, delivery, review, payment, seller and geography queries
- Team analytics → adds date-filtered fulfillment, sales and seller-ranking APIs

## Implemented

- Responsive operations shell and navigation
- Live dashboard metrics and sales/fulfillment charts
- Live order filters and pagination
- Order detail drawer with items, payments and reviews
- Real database-copy status correction through `PATCH /api/orders/{order_id}/status`
- Loading, empty and error handling
- Live customers directory with related-order drawer
- Live product catalog with translated categories and performance details
- Live seller directory with delivered-order performance
- Live analytics metrics, charts and summary tables

## Build

```powershell
pnpm lint
pnpm build
```

The production build is created in `dist/`.

## Data rules

- Merchandise value uses `order_items.price` and excludes freight.
- Freight is shown separately.
- Multiple order items, payments and reviews are normalized without multiplying totals.
- Status correction changes only the MariaDB project copy, never the original CSV files.
- The order-status distribution remains a documented dataset snapshot; order count, monthly sales and fulfillment metrics are requested from the live backend.

For the Chinese workflow and demonstration guide, see `docs/前端流程报告.md`.
