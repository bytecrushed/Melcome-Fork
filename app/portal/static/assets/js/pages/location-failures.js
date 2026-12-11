import { fetchLocationFailureLogs } from '../api/attendance-api.js';
import { parseUKDate } from '../utils.js';

const DAY_NAMES   = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

const RANGE_BEFORE = 45;
const RANGE_AFTER  = 60;



let _activeDate = null;
let _dateRange  = [];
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

function buildDateRange(centerDate) {
  const center = new Date(centerDate);
  center.setHours(0, 0, 0, 0);
  return Array.from({ length: RANGE_BEFORE + RANGE_AFTER + 1 }, (_, i) => {
    const d = new Date(center);
    d.setDate(center.getDate() + (i - RANGE_BEFORE));
    return d;
  });
}

function fmtDateTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleString('en-US', {
    day: '2-digit', month: 'short', year: 'numeric',
    hour: '2-digit', minute: '2-digit', second: '2-digit',
    hour12: true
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

function scrollActiveTabIntoView() {
  const row    = document.getElementById('cl-tabs-scroll');
  const active = row?.querySelector('.shift-date-tab.active');
  if (!row || !active) return;
  const offset = active.offsetLeft - (row.clientWidth / 2) + (active.offsetWidth / 2);
  row.scrollLeft = offset;
}

/* ── Date tabs ────────────────────────────────────────────────── */
function renderDateTabs() {
  const container = document.getElementById('cl-date-tabs');
  if (!container) return;

  const todayStr = toDateStr(new Date());

  container.innerHTML = `
    <div class="shift-date-picker-row">
      <div style="flex:1"></div>
      <label style="font-size:13px;color:var(--text-3);font-weight:500;white-space:nowrap">Jump to date</label>
      <input type="date" id="cl-date-picker" value="${_activeDate}"
             onclick="this.showPicker()"
             style="padding:6px 10px;border-radius:8px;border:1.5px solid var(--border);
                    font-size:13px;color:var(--text);background:#fff;cursor:pointer">
    </div>
    <div style="display:flex;align-items:center;gap:4px">
      <button class="tab-scroll-arrow" onclick="document.getElementById('cl-tabs-scroll').scrollBy({left:-240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
      </button>
      <div class="shift-tabs-row" id="cl-tabs-scroll" style="flex:1">
        ${_dateRange.map(d => {
          const ds       = toDateStr(d);
          const isToday  = ds === todayStr;
          const isActive = ds === _activeDate;
          return `<button
            class="shift-date-tab${isActive ? ' active' : ''}${isToday ? ' today' : ''}"
            data-date="${ds}"
            onclick="window._clSetDate('${ds}')">
            <span class="sdt-day">${DAY_NAMES[d.getDay()]}</span>
            <span class="sdt-num">${d.getDate()}</span>
            <span class="sdt-month">${MONTH_NAMES[d.getMonth()]} ${d.getFullYear()}</span>
            ${isToday ? '<span class="sdt-today">Today</span>' : ''}
          </button>`;
        }).join('')}
      </div>
      <button class="tab-scroll-arrow" onclick="document.getElementById('cl-tabs-scroll').scrollBy({left:240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>`;

  document.getElementById('cl-date-picker')?.addEventListener('change', e => {
    const ds = e.target.value;
    if (!ds) return;
    _activeDate = ds;
    _dateRange  = buildDateRange(new Date(ds + 'T00:00:00'));
    renderDateTabs();
    fetchAndRender(ds);
  });

  requestAnimationFrame(scrollActiveTabIntoView);
}

/* ── Row HTML ─────────────────────────────────────────────────── */
function rowHTML(rec) {
  const dist    = parseFloat(rec.distance_meters ?? rec.distance ?? 0);
  const allowed = parseFloat(rec.allowed_radius  ?? rec.radius   ?? 0);
  const over    = (!isNaN(dist) && !isNaN(allowed) && allowed > 0)
    ? dist - allowed
    : null;
  const overStr = (over !== null && over > 0)
    ? `<div style="font-size:11px;color:var(--red);margin-top:2px">+${Math.round(over)} m over</div>`
    : '';

  const staffLat = rec.staff_lat  ?? rec.guard_lat  ?? null;
  const staffLon = rec.staff_lon  ?? rec.guard_lon  ?? null;
  const mapsLink = (staffLat && staffLon)
    ? `<a href="https://maps.google.com/?q=${staffLat},${staffLon}" target="_blank" rel="noopener"
          style="font-size:11px;color:var(--g);text-decoration:none">
         ${staffLat}, ${staffLon}
         <svg width="10" height="10" viewBox="0 0 12 12" fill="none" stroke="currentColor" stroke-width="1.8"
              style="vertical-align:-1px;margin-left:2px">
           <path d="M5 2H2v8h8V7M7 2h3v3M10 2L5 7"/>
         </svg>
       </a>`
    : '—';

  const fullName  = escHtml(rec.full_name  || rec.staff_name || '—');
  const staffId   = escHtml(rec.staff_id   || '');
  const placeName = escHtml(rec.place_name || rec.location_name || '—');

  return `
    <tr>
      <td style="min-width:180px">
        <div style="font-weight:500;font-size:14px">${fullName}</div>
        ${staffId ? `<div style="font-size:11px;color:var(--text-3);margin-top:1px">${staffId}</div>` : ''}
      </td>
      <td style="min-width:160px;font-size:14px;color:var(--text-2)">${placeName}</td>
      <td style="white-space:nowrap">${directionBadge(rec.direction ?? rec.clock_direction ?? rec.type ?? '')}</td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">${fmtDateTime(rec.attempted_at ?? rec.created_at ?? rec.timestamp ?? null)}</td>
      <td style="font-size:13px">${mapsLink}</td>
      <td style="font-size:14px;font-weight:600;color:${dist > allowed && allowed > 0 ? 'var(--red)' : 'var(--text)'};white-space:nowrap">
        ${fmtDistance(rec.distance_meters ?? rec.distance ?? null)}
        ${overStr}
      </td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">
        ${fmtDistance(rec.allowed_radius ?? rec.radius ?? null)}
      </td>
    </tr>`;
}

/* ── Fetch + render ───────────────────────────────────────────── */
async function fetchAndRender(dateStr) {
  if (_loading) return;
  _loading = true;

  const tbody  = document.getElementById('cl-table-body');
  const infoEl = document.getElementById('cl-pg-info');
  if (!tbody) { _loading = false; return; }

  tbody.innerHTML = Array(4).fill(`
    <tr>
      <td><div class="sk-line" style="width:70%"></div></td>
      <td><div class="sk-line" style="width:60%"></div></td>
      <td><div class="sk-line" style="width:40%"></div></td>
      <td><div class="sk-line" style="width:55%"></div></td>
      <td><div class="sk-line" style="width:50%"></div></td>
      <td><div class="sk-line" style="width:35%"></div></td>
      <td><div class="sk-line" style="width:35%"></div></td>
    </tr>`).join('');
  if (infoEl) infoEl.textContent = 'Loading…';

  try {
    const data    = await fetchLocationFailureLogs(dateStr);
    const records = Array.isArray(data) ? data
                  : Array.isArray(data?.results) ? data.results
                  : Array.isArray(data?.items)   ? data.items
                  : [];

    if (infoEl) {
      infoEl.textContent = records.length
        ? `${records.length} failure${records.length !== 1 ? 's' : ''} on this day`
        : 'No location failures on this day';
    }

    if (!records.length) {
      tbody.innerHTML = `
        <tr>
          <td colspan="7" style="text-align:center;padding:52px 24px">
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.5"
                 stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 14px">
              <path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7z"/>
              <circle cx="12" cy="9" r="2.5"/>
            </svg>
            <div style="color:var(--text-3);font-size:15px">No location failures logged for this day</div>
          </td>
        </tr>`;
    } else {
      tbody.innerHTML = records.map(rowHTML).join('');
    }
  } catch (e) {
    tbody.innerHTML = `
      <tr>
        <td colspan="7" style="text-align:center;padding:32px;color:var(--red)">
          Failed to load logs — ${escHtml(e.message)}
        </td>
      </tr>`;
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
      <div style="display:flex;align-items:center;gap:6px;margin-bottom:4px">
        <button class="tab-scroll-arrow"
          onclick="document.getElementById('cl-table-scroll').scrollBy({left:-300,behavior:'smooth'})">
          <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
        </button>
        <div id="cl-table-scroll"
             style="flex:1;overflow-x:auto;scrollbar-width:thin;scrollbar-color:var(--border) transparent">
          <table style="min-width:860px;width:100%;table-layout:auto">
            <thead>
              <tr>
                <th style="min-width:180px;white-space:nowrap">Staff</th>
                <th style="min-width:160px;white-space:nowrap">Shift location</th>
                <th style="min-width:110px;white-space:nowrap">Direction</th>
                <th style="min-width:170px;white-space:nowrap">Attempted at</th>
                <th style="min-width:170px;white-space:nowrap">Staff location</th>
                <th style="min-width:120px;white-space:nowrap">Distance</th>
                <th style="min-width:120px;white-space:nowrap">Allowed radius</th>
              </tr>
            </thead>
            <tbody id="cl-table-body"></tbody>
          </table>
        </div>
        <button class="tab-scroll-arrow"
          onclick="document.getElementById('cl-table-scroll').scrollBy({left:300,behavior:'smooth'})">
          <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
        </button>
      </div>
    </div>`;
}

/* ── Public entry point ───────────────────────────────────────── */
export function initLocationFailures() {
  _loading    = false;
  const today = new Date();
  _activeDate = toDateStr(today);
  _dateRange  = buildDateRange(today);

  renderDateTabs();
  renderPageShell();
  fetchAndRender(_activeDate);

  window._clSetDate = function(dateStr) {
    _activeDate = dateStr;
    const picker = document.getElementById('cl-date-picker');
    if (picker) picker.value = dateStr;
    renderDateTabs();
    fetchAndRender(dateStr);
  };
}
