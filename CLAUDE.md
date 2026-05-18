# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Factory Inventory Management System — full-stack demo with Vue 3 frontend, Python FastAPI backend, and in-memory mock data (no database).

## Commands

**Backend** (Python FastAPI, port 8001):
```bash
cd server
uv run python main.py          # start server
uv run pytest ../tests/backend -v          # run all backend tests
uv run pytest ../tests/backend/test_inventory.py -v   # run single test file
uv run pytest ../tests/backend -v -k "test_get_all"   # run single test by name
```

**Frontend** (Vue 3 + Vite, port 3000):
```bash
cd client
npm install
npm run dev      # start dev server
npm run build    # production build → client/dist/
```

## Architecture

### Filter System (global state)

`client/src/composables/useFilters.js` holds **module-level refs** — not instance state. This makes it a true singleton: any component that calls `useFilters()` reads and writes the same four reactive values (`selectedPeriod`, `selectedLocation`, `selectedCategory`, `selectedStatus`). `FilterBar.vue` writes to it; every view reads from it via `getCurrentFilters()` and passes the result to `api.js` on load and on `watch`.

The `selectedLocation` ref maps to the `warehouse` query param sent to the API.

### Data flow

```
FilterBar.vue (writes) → useFilters singleton
Views (read) → getCurrentFilters() → api.js → FastAPI query params → in-memory filter → Pydantic → response
```

All HTTP calls are centralised in `client/src/api.js`. Views never call axios directly.

### Backend data loading

`server/mock_data.py` loads all JSON files from `server/data/` at **import time** into module-level variables. FastAPI imports these variables in `server/main.py`. Data resets on every server restart. Two shared filter helpers in `main.py` handle all endpoints: `apply_filters()` (warehouse/category/status) and `filter_by_month()` (YYYY-MM string or Q1-2025 quarter keys).

### i18n

`client/src/composables/useI18n.js` is a singleton composable backed by locale dictionaries in `client/src/locales/en.js` and `client/src/locales/ja.js`. All user-visible strings must go through `t('key')`. `useAuth.js` switches mock user data (name, job title, tasks) based on `currentLocale`.

### Currency formatting

`client/src/utils/currency.js` provides `formatCurrency(value, currencyCode)`. The selected currency is managed in the Dashboard view and passed as a prop/composable value where needed.

## Critical Tool Usage Rules

### Subagents
Use the Task tool with these specialized subagents for appropriate tasks:

- **vue-expert**: Use for Vue 3 frontend features, UI components, styling, and client-side functionality
  - **MANDATORY RULE: ANY time you need to create or significantly modify a .vue file, you MUST delegate to vue-expert**
- **code-reviewer**: Use after writing significant code to review quality and best practices
- **Explore**: Use for codebase exploration and pattern searches
- **general-purpose**: Use for complex multi-step tasks

### Skills
- **backend-api-test**: Use when writing or modifying tests in `tests/backend/` with pytest and FastAPI TestClient

### MCP Tools
- **ALWAYS use GitHub MCP tools** (`mcp__github__*`) for ALL GitHub operations
  - Exception: local branches — use `git checkout -b` instead
- **ALWAYS use Playwright MCP tools** (`mcp__playwright__*`) for browser testing
  - Frontend: `http://localhost:3000` | API: `http://localhost:8001`

## API Endpoints

| Endpoint | Filters |
|---|---|
| `GET /api/inventory` | warehouse, category |
| `GET /api/orders` | warehouse, category, status, month |
| `GET /api/dashboard/summary` | warehouse, category, status, month |
| `GET /api/demand` | none |
| `GET /api/backlog` | none (adds `has_purchase_order` flag dynamically) |
| `GET /api/spending/summary|monthly|categories|transactions` | none |
| `GET /api/reports/quarterly` | none |
| `GET /api/reports/monthly-trends` | none |
| `GET /api/tasks` | none |
| `POST /api/tasks` | — |
| `DELETE /api/tasks/{id}` | — |
| `PATCH /api/tasks/{id}` | — (toggle complete) |
| `POST /api/purchase-orders` | — |
| `GET /api/purchase-orders/{backlog_item_id}` | — |

## Key Constraints

1. Inventory filters do **not** support `month` — inventory has no time dimension
2. Revenue goals: $800K/month (single month filter), $9.6M YTD (all months)
3. `has_purchase_order` on backlog items is computed at request time from the in-memory `purchase_orders` list — not stored in JSON
4. Always update Pydantic models in `main.py` when changing JSON data structure in `server/data/`
5. Use unique `v-for` keys (`sku`, `id`, `month`) — never array index

## Design System

Global CSS classes (`.card`, `.badge`, `.stat-card`, `.table-container`, etc.) are defined in `client/src/App.vue` `<style>` (unscoped). Component styles use `<style scoped>`.

- Colors: slate/gray (`#0f172a`, `#64748b`, `#e2e8f0`)
- Status badges: `success` / `warning` / `danger` / `info`
- Charts: custom SVG with CSS Grid layouts
- No emojis in UI
