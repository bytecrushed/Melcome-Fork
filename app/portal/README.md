# Melcombe Portal

**Staff management portal for Melcombe Security** — a single-page application for managing staff onboarding, shifts, rotas, locations, attendance, and notifications.

Built as a **vanilla JavaScript SPA**: no framework, no build step, no package manager. Just static HTML/CSS/JS served over HTTP.

---

## Features

- **Staff management** — onboarding review/approval workflow, status tracking (pending → active → suspended/closed), full profile view with document verification
- **Shifts** — create, assign, clock staff in/out, cancel, view by date
- **Rota builder** — weekly (Monday–Sunday) rota planner with a visual, location-grouped shift-column layout
- **Locations** — venue management with postcode autocomplete and photo upload
- **Attendance** — daily attendance tracking and clock-in/out failure logs (location verification)
- **Notifications** — real-time in-app notifications over WebSocket, with sound + toast alerts
- **Performance dashboards** — charts and workforce trend reporting
- **Global search** — search staff and locations from the top bar

---

## Getting started

The app **must** be served over HTTP — opening `index.html` directly via `file://` will not work, since ES modules and `fetch()` both require a real origin.

```bash
python -m http.server 8080
# or
npx serve .
```

Then open **http://localhost:8080**.

> **Don't use the VS Code "Live Server" extension** — its live-reload script injection has been known to corrupt/stale-cache served files for this app. Use `python -m http.server` or `npx serve` instead.

The app deploys to GitHub Pages as-is (no build step needed).

---

## Project structure

```
index.html                  Shell only — sidebar, topbar, empty <main id="content">
pages/*.html                 HTML partials injected per route (fetched by app.js)
modals/*.html                Modal partials, loaded once at startup

assets/
  css/
    main.css                 Sole stylesheet entry point (@imports everything else)
    variables.css             App-wide colour palette / design tokens
    pages/*.css               Per-page styles
  js/
    app.js                    Sole <script type="module"> entry — routing, modal
                               loading, auth flow, and all window.* globals
    config.js                 API_BASE + every backend endpoint path
    auth.js                   Login, token storage, session helpers
    utils.js                  Shared helpers (dates, postcode lookup, etc.)
    ui.js                     Shared confirm/success modal helpers
    api/                      One file per API domain (staff, shifts, locations,
                               attendance, notifications, rota)
    pages/                    One render module per non-staff page
    staff/                    Staff list/detail/review modules
    store/                    In-memory bucketed staff store
```

---

## Architecture at a glance

- **Routing** — `navigate(page)` in `app.js` fetches `pages/{page}.html`, injects it into `#content`, and calls that page's render function. Partials are cached after first fetch.
- **API layer** — everything goes through `assets/js/api/client.js`, which attaches the bearer token and transparently handles 401 → refresh → retry. Endpoint paths live centrally in `config.js`.
- **State** — `assets/js/store/staff-store.js` holds staff records in status-keyed buckets (active/pending/invited/rejected/suspended/closed).
- **Auth** — JWT access + refresh tokens in `localStorage`; `POST /users/login` on sign-in, silent refresh on 401.
- **Real-time** — a WebSocket connection opens on login for live notifications (toast + sound + badge count), auto-reconnecting on drop.
- **window globals** — since ES modules don't expose functions to inline `onclick` handlers in fetched HTML, every such handler is assigned to `window.*` (mostly in `app.js`; the Rota page self-registers its own).

Full conventions and gotchas are documented in [`CLAUDE.md`](CLAUDE.md) for anyone (human or AI) working on this codebase.

---

## Rota module

The Rota page (`pages/rota.js` + `pages/rota.html` + `assets/css/pages/rota.css`) is a fully live, server-backed weekly rota planner:

- Rotas always run **Monday → Sunday** — the Create Rota modal enforces this (rejects non-Monday start dates, auto-computes the read-only end date).
- Each rota is a page of **location blocks**, each holding a horizontally-scrolling strip of that venue's shifts, ordered chronologically, with prominent AM/PM start–end times and dates.
- Add/delete shift are fully wired to the real backend; shift dates are restricted to the open rota's own week.
- **Not yet wired to a backend endpoint:** assigning staff to a shift, and publishing a rota (both currently show a "coming soon" toast — the backend doesn't expose these yet).
- Shift **descriptions** aren't returned by the backend's `GET` endpoint, so the UI caches them locally (per-browser) at creation time as a display-only convenience, falling back to ordinal naming ("First shift", "Second shift"...) when no cached description exists.

See [`rota_api_documentation.md`](rota_api_documentation.md) for the backend endpoint reference and [`rota_api_integration_plan.md`](rota_api_integration_plan.md) for the phased integration history.

---

## API reference

- [`api_documentation.md`](api_documentation.md) — full endpoint reference for Users, Shifts, Locations, Attendance, and Notifications.
- [`rota_api_documentation.md`](rota_api_documentation.md) — Rota-specific endpoints.

---

## Notes

- `assets/js/data/*-data.js` are unused leftovers from early prototyping — nothing imports them.
- `rota_builder.html` at the repo root is a standalone design prototype, not part of the live app — the real, integrated Rota page is `pages/rota.js`/`pages/rota.html`.
