import { fetchLocationFailureLogs } from '../api/attendance-api.js';
import { parseUKDate } from '../utils.js';
import { renderMonthDaySelector } from '../date-selectors.js';

let _activeDate = null;
let _loading    = false;

/* ── Helpers ──────────────────────────────────────────────────── */
function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

function toDateStr(d) {
  const y  = d.getFullYear();
  const m  = String(d.getMonth() + 1).padStart(2, '0');
  const dy = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${dy}`;
}

function fmtDateTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleString('en-GB', {
    day: '2-digit', month: 'short', year: 'numeric',
    hour: '2-digit', minute: '2-digit', second: '2-digit',
    hour12: false
  }) : '—';
}

function fmtDistance(meters) {
  if (meters == null) return '—';
  const m = parseFloat(meters);
  if (isNaN(m)) return '—';
  return m >= 1000 ? `${(m / 1000).toFixed(2)} km` : `${Math.round(m)} m`;
}

function directionBadge(direction) {
  if (!direction) return '—';
  const d = direction.toLowerCase();
  if (d === 'in' || d === 'clock_in' || d === 'clock-in') {
    return `<span class="pill pill-green" style="font-size:11px">Clock In</span>`;
  }
  if (d === 'out' || d === 'clock_out' || d === 'clock-out') {
    return `<span class="pill pill-amber" style="font-size:11px">Clock Out</span>`;
  }
  return `<span class="pill pill-gray" style="font-size:11px">${escHtml(direction)}</span>`;
}

/* ── Month/day selector ──────────────────────────────────────── */
function renderDateSelector() {
  const container = document.getElementById('cl-date-selector');
  if (!container) return;

  renderMonthDaySelector(container, _activeDate, date => {
    _activeDate = date;
    renderDateSelector();
    fetchAndRender(date);
  }, 'location-failure-date');
}

let _records = [];
let _filtered = [];
let _searchQ = '';
let _dirFilter = 'all';

function normDirection(dir) {
  const d = String(dir || '').toLowerCase();
  if (d === 'in' || d === 'clock_in' || d === 'clock-in') return 'in';
  if (d === 'out' || d === 'clock_out' || d === 'clock-out') return 'out';
  return 'other';
}

function applyFailureFilters() {
  const grid   = document.getElementById('cl-tile-grid');
  const infoEl = document.getElementById('cl-pg-info');
  if (!grid) return;

  const q = _searchQ.toLowerCase();
  _filtered = _records.filter(rec => {
    if (_dirFilter !== 'all' && normDirection(rec.direction ?? rec.clock_direction ?? rec.type) !== _dirFilter) return false;
    if (q) {
      const hit = (rec.full_name || rec.staff_name || '').toLowerCase().includes(q)
        || (rec.staff_id || '').toLowerCase().includes(q)
        || (rec.place_name || rec.location_name || '').toLowerCase().includes(q);
      if (!hit) return false;
    }
    return true;
  });

  const hasFilters = !!_searchQ || _dirFilter !== 'all';
  if (infoEl) {
    infoEl.textContent = _records.length
      ? `${_records.length} failure${_records.length !== 1 ? 's' : ''} on this day${hasFilters ? ` · ${_filtered.length} matching` : ''}`
      : 'No location failures on this day';
  }

  if (!_filtered.length) {
    grid.innerHTML = `
      <div class="tile-empty">
        <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"
             stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px;opacity:.5">
          <path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7z"/>
          <circle cx="12" cy="9" r="2.5"/>
        </svg>
        <div>${hasFilters ? 'No location failures match these filters' : 'No location failures logged for this day'}</div>
        ${hasFilters ? `<button class="btn btn-sm" style="margin-top:12px" onclick="window._clClearFilters()">Clear filters</button>` : ''}
      </div>`;
    return;
  }

  grid.innerHTML = _filtered.map((rec, idx) => tileHTML(rec, idx)).join('');
}

/* ── Tile HTML ────────────────────────────────────────────────── */
function tileHTML(rec, idx) {
  const dist    = parseFloat(rec.distance_meters ?? rec.distance ?? 0);
  const allowed = parseFloat(rec.allowed_radius  ?? rec.radius   ?? 0);
  const isOver  = !isNaN(dist) && !isNaN(allowed) && allowed > 0 && dist > allowed;
  const fullName  = escHtml(rec.full_name  || rec.staff_name || '—');
  const staffId   = escHtml(rec.staff_id   || '');
  const placeName = escHtml(rec.place_name || rec.location_name || '—');
  const distText  = fmtDistance(rec.distance_meters ?? rec.distance ?? null);
  const radText   = fmtDistance(rec.allowed_radius  ?? rec.radius   ?? null);

  return `
    <div class="record-tile" onclick="window.openLocationFailureDetail(${idx})" role="button" tabindex="0">
      <div class="record-tile-head">
        <div style="min-width:0;flex:1">
          <div class="record-tile-title">${fullName}</div>
          <div class="record-tile-sub">${staffId || 'Staff'}</div>
        </div>
        ${directionBadge(rec.direction ?? rec.clock_direction ?? rec.type ?? '')}
      </div>
      <div class="record-tile-meta">
        <div class="record-tile-row">
          <span class="record-tile-label">Location</span>
          <span class="record-tile-val">${placeName}</span>
        </div>
        <div class="record-tile-row">
          <span class="record-tile-label">Distance</span>
          <span class="record-tile-val" style="color:${isOver ? 'var(--red)' : 'var(--text)'}">${distText} (max ${radText})</span>
        </div>
        <div class="record-tile-row">
          <span class="record-tile-label">Attempted</span>
          <span class="record-tile-val">${fmtDateTime(rec.attempted_at ?? rec.created_at ?? rec.timestamp ?? null)}</span>
        </div>
      </div>
      <div class="record-tile-footer">
        <span class="record-tile-label">${isOver ? `+${Math.round(dist - allowed)} m over limit` : ''}</span>
        <span class="record-tile-hint">Details →</span>
      </div>
    </div>`;
}

window.openLocationFailureDetail = function(idx) {
  const rec = _filtered[idx];
  if (!rec) return;
  const panel = document.getElementById('record-detail-content');
  if (!panel || !window.openRecordDetail) return;

  const dist     = parseFloat(rec.distance_meters ?? rec.distance ?? 0);
  const allowed  = parseFloat(rec.allowed_radius  ?? rec.radius   ?? 0);
  const over     = (!isNaN(dist) && !isNaN(allowed) && allowed > 0 && dist > allowed) ? `+${Math.round(dist - allowed)} m` : '—';
  const staffLat = rec.staff_lat ?? rec.guard_lat ?? null;
  const staffLon = rec.staff_lon ?? rec.guard_lon ?? null;
  const mapsHtml = (staffLat && staffLon)
    ? `<a href="https://maps.google.com/?q=${staffLat},${staffLon}" target="_blank" rel="noopener"
          style="color:var(--g);font-weight:600;text-decoration:underline">${escHtml(`${staffLat}, ${staffLon}`)} ↗</a>`
    : '—';

  panel.innerHTML = `
    <div class="card" style="margin-bottom:16px">
      <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap">
        <div>
          <div style="font-size:18px;font-weight:700;color:var(--text)">${escHtml(rec.full_name || rec.staff_name || '—')}</div>
          ${rec.staff_id ? `<div style="font-size:13px;color:var(--text-3);margin-top:2px">${escHtml(rec.staff_id)}</div>` : ''}
        </div>
        ${directionBadge(rec.direction ?? rec.clock_direction ?? rec.type ?? '')}
      </div>
    </div>
    <div class="tile-detail-grid">
      <div class="tile-detail-item">
        <div class="tile-detail-label">Shift location</div>
        <div class="tile-detail-value">${escHtml(rec.place_name || rec.location_name || '—')}</div>
      </div>
      <div class="tile-detail-item">
        <div class="tile-detail-label">Attempted at</div>
        <div class="tile-detail-value">${escHtml(fmtDateTime(rec.attempted_at ?? rec.created_at ?? rec.timestamp ?? null))}</div>
      </div>
      <div class="tile-detail-item">
        <div class="tile-detail-label">Distance</div>
        <div class="tile-detail-value" style="color:${over !== '—' ? 'var(--red)' : 'var(--text)'}">${escHtml(fmtDistance(rec.distance_meters ?? rec.distance ?? null))}</div>
      </div>
      <div class="tile-detail-item">
        <div class="tile-detail-label">Allowed radius</div>
        <div class="tile-detail-value">${escHtml(fmtDistance(rec.allowed_radius ?? rec.radius ?? null))}</div>
      </div>
      <div class="tile-detail-item">
        <div class="tile-detail-label">Over limit</div>
        <div class="tile-detail-value" style="color:${over !== '—' ? 'var(--red)' : 'var(--text)'}">${escHtml(over)}</div>
      </div>
      <div class="tile-detail-item">
        <div class="tile-detail-label">Staff coordinates</div>
        <div class="tile-detail-value">${mapsHtml}</div>
      </div>
    </div>`;

  window.openRecordDetail('Location exception');
};

/* ── Fetch + render ───────────────────────────────────────────── */
async function fetchAndRender(dateStr) {
  if (_loading) return;
  _loading = true;

  const grid   = document.getElementById('cl-tile-grid');
  const infoEl = document.getElementById('cl-pg-info');
  if (!grid) { _loading = false; return; }

  grid.innerHTML = Array(6).fill(`
    <div class="sk-card" style="margin-bottom:0;padding:16px 18px">
      <div class="sk sk-title" style="width:65%;margin-bottom:10px"></div>
      <div class="sk sk-text" style="width:45%;margin-bottom:14px"></div>
      <div class="sk sk-text" style="width:80%;margin-bottom:8px"></div>
      <div class="sk sk-text-sm" style="width:55%"></div>
    </div>`).join('');
  if (infoEl) infoEl.textContent = 'Loading…';

  try {
    const data    = await fetchLocationFailureLogs(dateStr);
    const records = Array.isArray(data) ? data
                  : Array.isArray(data?.results) ? data.results
                  : Array.isArray(data?.items)   ? data.items
                  : [];
    _records = records;
    applyFailureFilters();
  } catch (e) {
    _records = [];
    _filtered = [];
    grid.innerHTML = `<div class="tile-error">Failed to load logs — ${escHtml(e.message)}</div>`;
    if (infoEl) infoEl.textContent = '';
  } finally {
    _loading = false;
  }
}

/* ── Render page shell ────────────────────────────────────────── */
function renderPageShell() {
  const wrap = document.getElementById('cl-card-wrap');
  if (!wrap) return;

  wrap.innerHTML = `
    <div class="card">
      <div class="card-header">
        <div>
          <div class="card-title">Location exceptions</div>
          <div class="card-sub" id="cl-pg-info">Loading…</div>
        </div>
      </div>
      <div class="filter-bar">
        <div class="search-box">
          <svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><circle cx="6.5" cy="6.5" r="4.5"/><path d="M11 11l3 3"/></svg>
          <input type="text" id="cl-search" placeholder="Search staff or location…" aria-label="Search location exceptions">
        </div>
        <select id="cl-direction-filter" aria-label="Filter by direction">
          <option value="all">All directions</option>
          <option value="in">Clock In</option>
          <option value="out">Clock Out</option>
        </select>
      </div>
      <div id="cl-tile-grid" class="tile-grid"></div>
    </div>`;

  const searchEl = document.getElementById('cl-search');
  if (searchEl) {
    searchEl.oninput = () => {
      _searchQ = searchEl.value.trim();
      applyFailureFilters();
    };
  }
  const dirEl = document.getElementById('cl-direction-filter');
  if (dirEl) {
    dirEl.onchange = () => {
      _dirFilter = dirEl.value;
      applyFailureFilters();
    };
  }
  window._clClearFilters = () => {
    _searchQ = '';
    _dirFilter = 'all';
    if (searchEl) searchEl.value = '';
    if (dirEl) dirEl.value = 'all';
    applyFailureFilters();
  };
}

/* ── Public entry point ───────────────────────────────────────── */
export function initLocationFailures() {
  _loading    = false;
  _searchQ    = '';
  _dirFilter  = 'all';
  const today = new Date();
  _activeDate = toDateStr(today);

  renderDateSelector();
  renderPageShell();
  fetchAndRender(_activeDate);
}
