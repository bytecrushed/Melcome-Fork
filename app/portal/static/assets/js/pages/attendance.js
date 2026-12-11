import { fetchAttendanceByDate } from '../api/attendance-api.js';
import { API_BASE } from '../config.js';
import { parseUKDate } from '../utils.js';
import { initLocationFailures } from './location-failures.js';

const DAY_NAMES   = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

const RANGE_BEFORE = 45;
const RANGE_AFTER  = 60;

let _activeDate   = null;
let _dateRange    = [];
let _allRecords   = [];
let _filtered     = [];
let _searchQ      = '';
let _statusFilter = 'all';
let _loading      = false;
let _locationFailuresInitialized = false;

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

function fmtTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true }) : '—';
}

function calcDuration(inIso, outIso) {
  if (!inIso || !outIso) return '—';
  const inDt = parseUKDate(inIso);
  const outDt = parseUKDate(outIso);
  if (!inDt || !outDt) return '—';
  const diff = (outDt - inDt) / 3600000;
  return diff >= 0 ? `${diff.toFixed(1)} h` : '—';
}

function scrollActiveTabIntoView() {
  const row    = document.getElementById('att-tabs-scroll');
  const active = row?.querySelector('.shift-date-tab.active');
  if (!row || !active) return;
  const offset = active.offsetLeft - (row.clientWidth / 2) + (active.offsetWidth / 2);
  row.scrollLeft = offset;
}

/* ── Status helpers ───────────────────────────────────────────── */
function derivedStatus(rec) {
  const hasIn    = !!rec.clock_in_time;
  const hasOut   = !!rec.clock_out_time;
  const endParsed = parseUKDate(rec.end);
  const shiftEnded = endParsed && endParsed < new Date();

  if (rec.shift_status === 'cancelled' || rec.status === 'cancelled' || rec.shift_status === 'Cancelled' || rec.status === 'Cancelled') return 'cancelled';
  if (rec.assignment_status === 'declined' || rec.assignment_status === 'Declined') return 'declined';
  if (hasIn && hasOut)  return 'completed';
  if (hasIn && !hasOut) return shiftEnded ? 'never-clocked-out' : 'ongoing';
  /* no clock data */   return shiftEnded ? 'never-clocked-in'  : 'pending-clockin';
}

function statusPill(rec) {
  const s = derivedStatus(rec);
  const map = {
    'completed':        ['pill-green', 'Completed'],
    'ongoing':          ['pill-amber', 'Ongoing'],
    'pending-clockin':  ['pill-gray',  'Pending clock-in'],
    'never-clocked-in': ['pill-red',   'No show'],
    'never-clocked-out':['pill-amber', 'Missed clock out'],
    'declined':         ['pill-red',   'Declined'],
    'cancelled':        ['pill-red',   'Cancelled'],
    'pending':          ['pill-gray',  'Pending response'],
  };
  const [cls, label] = map[s] || ['pill-gray', s];
  return `<span class="pill ${cls}">${label}</span>`;
}

function avatarEl(rec, size = 36) {
  const name = escHtml(rec.full_name || rec.staff_id || `#${rec.user_id}`);
  const ini  = (rec.full_name || '?').trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase();
  const picPath = rec.profile_pic;
  const picUrl  = picPath
    ? `${API_BASE}/${picPath}`
    : `${API_BASE}/users/download/profile_pic/${rec.user_id}`;

  return `
    <img src="${escHtml(picUrl)}" alt="${name}"
         style="width:${size}px;height:${size}px;border-radius:50%;object-fit:cover;border:2px solid #c8e6cf;flex-shrink:0"
         onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">
    <div style="width:${size}px;height:${size}px;border-radius:50%;background:var(--g3);color:var(--g);
                display:none;align-items:center;justify-content:center;
                font-size:${Math.round(size * 0.35)}px;font-weight:700;flex-shrink:0">${ini}</div>`;
}

/* ── Date tabs ────────────────────────────────────────────────── */
function renderDateTabs() {
  const container = document.getElementById('attendance-date-tabs');
  if (!container) return;

  const todayStr   = toDateStr(new Date());
  const activeDate = _dateRange.find(d => toDateStr(d) === _activeDate);
  const monthLabel = activeDate
    ? `${MONTH_NAMES[activeDate.getMonth()]} ${activeDate.getFullYear()}`
    : '';

  container.innerHTML = `
    <div class="shift-date-picker-row">
      <div style="flex:1"></div>
      <label style="font-size:13px;color:var(--text-3);font-weight:500;white-space:nowrap">Jump to date</label>
      <input type="date" id="att-date-picker" value="${_activeDate}"
             onclick="this.showPicker()"
             style="padding:6px 10px;border-radius:8px;border:1.5px solid var(--border);
                    font-size:13px;color:var(--text);background:#fff;cursor:pointer">
    </div>
    <div style="display:flex;align-items:center;gap:4px">
      <button class="tab-scroll-arrow" onclick="document.getElementById('att-tabs-scroll').scrollBy({left:-240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
      </button>
      <div class="shift-tabs-row" id="att-tabs-scroll" style="flex:1">
        ${_dateRange.map(d => {
          const ds       = toDateStr(d);
          const isToday  = ds === todayStr;
          const isActive = ds === _activeDate;
          return `<button
            class="shift-date-tab${isActive ? ' active' : ''}${isToday ? ' today' : ''}"
            data-date="${ds}"
            onclick="window._attendSetDate('${ds}')">
            <span class="sdt-day">${DAY_NAMES[d.getDay()]}</span>
            <span class="sdt-num">${d.getDate()}</span>
            <span class="sdt-month">${MONTH_NAMES[d.getMonth()]} ${d.getFullYear()}</span>
            ${isToday ? '<span class="sdt-today">Today</span>' : ''}
          </button>`;
        }).join('')}
      </div>
      <button class="tab-scroll-arrow" onclick="document.getElementById('att-tabs-scroll').scrollBy({left:240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>`;

  document.getElementById('att-date-picker')?.addEventListener('change', e => {
    const ds = e.target.value;
    if (!ds) return;
    _activeDate = ds;
    _dateRange  = buildDateRange(new Date(ds + 'T00:00:00'));
    renderDateTabs();
    fetchAndRender(ds);
  });

  requestAnimationFrame(scrollActiveTabIntoView);
}

/* ── Stats ────────────────────────────────────────────────────── */
function renderStats() {
  const counts = { completed: 0, ongoing: 0, 'pending-clockin': 0, 'never-clocked-in': 0, 'never-clocked-out': 0 };
  for (const r of _allRecords) {
    const s = derivedStatus(r);
    if (s in counts) counts[s]++;
  }
  const set = (id, val) => { const el = document.getElementById(id); if (el) el.textContent = val; };
  set('att-stat-completed',        counts['completed']);
  set('att-stat-ongoing',          counts['ongoing']);
  set('att-stat-pending',          counts['pending-clockin']);
  set('att-stat-never-clocked-in', counts['never-clocked-in']);
  set('att-stat-never-clocked-out',counts['never-clocked-out']);
}

/* ── Filters ──────────────────────────────────────────────────── */
function applyFilters() {
  const q = _searchQ.toLowerCase();
  _filtered = _allRecords.filter(r => {
    if (q) {
      const name  = (r.full_name || '').toLowerCase();
      const sid   = (r.staff_id  || '').toLowerCase();
      const venue = (r.place_name || '').toLowerCase();
      if (!name.includes(q) && !sid.includes(q) && !venue.includes(q)) return false;
    }
    if (_statusFilter !== 'all' && derivedStatus(r) !== _statusFilter) return false;
    return true;
  });
  renderTable();
}

/* ── Table ────────────────────────────────────────────────────── */
function renderTable() {
  const tbody  = document.getElementById('attendance-table-body');
  const infoEl = document.getElementById('attendance-pg-info');
  if (!tbody) return;

  if (!_filtered.length) {
    tbody.innerHTML = `
      <tr>
        <td colspan="7" style="text-align:center;padding:52px 24px">
          <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.4"
               stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 14px">
            <circle cx="12" cy="8" r="4"/><path d="M4 20c0-4 3.6-7 8-7s8 3 8 7"/>
          </svg>
          <div style="color:var(--text-3);font-size:15px">No attendance records for this day</div>
        </td>
      </tr>`;
    if (infoEl) infoEl.textContent = 'No records';
    return;
  }

  tbody.innerHTML = _filtered.map(r => rowHTML(r)).join('');

  const total = _filtered.length;
  if (infoEl) infoEl.textContent = `${total} record${total !== 1 ? 's' : ''}`;
}

function rowHTML(r) {
  const startDt = r.start ? parseUKDate(r.start) : null;
  const endDt   = r.end   ? parseUKDate(r.end)   : null;

  const shiftTimeStr = (startDt && endDt)
    ? `${fmtTime(r.start)} – ${fmtTime(r.end)}`
    : '—';

  const clockIn  = fmtTime(r.clock_in_time);
  const clockOut = fmtTime(r.clock_out_time);
  const duration = calcDuration(r.clock_in_time, r.clock_out_time);

  return `
    <tr>
      <td style="min-width:240px">
        <div style="display:flex;align-items:center;gap:10px">
          ${avatarEl(r, 34)}
          <div style="min-width:0">
            <div style="font-weight:500;font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${escHtml(r.full_name || '—')}</div>
            <div style="font-size:12px;color:var(--text-3);margin-top:1px">${escHtml(r.staff_id || '')}</div>
          </div>
        </div>
      </td>
      <td style="white-space:nowrap">
        <div style="font-weight:500;font-size:14px">${escHtml(r.place_name || '—')}</div>
        <div style="font-size:12px;color:var(--text-3);margin-top:1px">${escHtml(r.company || '')}</div>
      </td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">${shiftTimeStr}</td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">${clockIn}</td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">${clockOut}</td>
      <td style="font-size:13px;color:var(--text-2);white-space:nowrap">${duration}</td>
      <td style="white-space:nowrap">${statusPill(r)}</td>
    </tr>`;
}

/* ── Excel export ─────────────────────────────────────────────── */
window.exportAttendance = function() {
  if (!_filtered.length) {
    window.showToast?.('Export', 'No records to export');
    return;
  }

  const statusLabel = {
    'completed':         'Completed',
    'ongoing':           'Ongoing',
    'pending-clockin':   'Pending clock-in',
    'never-clocked-in':  'No show',
    'never-clocked-out': 'Missed clock out',
    'declined':          'Declined',
  };

  const rows = _filtered.map(r => {
    const startDt = r.start ? parseUKDate(r.start) : null;
    const endDt   = r.end   ? parseUKDate(r.end)   : null;
    const shiftTime = (startDt && endDt)
      ? `${fmtTime(r.start)} – ${fmtTime(r.end)}`
      : '';
    const s = derivedStatus(r);
    return {
      'Full Name':    r.full_name  || '',
      'Staff ID':     r.staff_id   || '',
      'Venue':        r.place_name || '',
      'Company':      r.company    || '',
      'Shift Time':   shiftTime,
      'Clock In':     fmtTime(r.clock_in_time)  === '—' ? '' : fmtTime(r.clock_in_time),
      'Clock Out':    fmtTime(r.clock_out_time) === '—' ? '' : fmtTime(r.clock_out_time),
      'Duration':     calcDuration(r.clock_in_time, r.clock_out_time) === '—' ? '' : calcDuration(r.clock_in_time, r.clock_out_time),
      'Status':       statusLabel[s] || s,
    };
  });

  const wb  = XLSX.utils.book_new();
  const ws  = XLSX.utils.json_to_sheet(rows);
  XLSX.utils.book_append_sheet(wb, ws, 'Attendance');

  const filename = `melcombe-attendance-${_activeDate}.xlsx`;
  XLSX.writeFile(wb, filename);
  window.showToast?.('Export', `Downloaded ${filename}`);
};

/* ── Date tab global ──────────────────────────────────────────── */
window._attendSetDate = function(dateStr) {
  _activeDate = dateStr;
  const picker = document.getElementById('att-date-picker');
  if (picker) picker.value = dateStr;
  renderDateTabs();
  fetchAndRender(dateStr);
};

/* ── Fetch + render ───────────────────────────────────────────── */
async function fetchAndRender(dateStr) {
  if (_loading) return;
  _loading = true;

  const tbody  = document.getElementById('attendance-table-body');
  const infoEl = document.getElementById('attendance-pg-info');
  if (!tbody) { _loading = false; return; }

  tbody.innerHTML = Array(4).fill(`
    <tr>
      <td><div class="sk-line" style="width:70%"></div></td>
      <td><div class="sk-line" style="width:55%"></div></td>
      <td><div class="sk-line" style="width:45%"></div></td>
      <td><div class="sk-line" style="width:35%"></div></td>
      <td><div class="sk-line" style="width:35%"></div></td>
      <td><div class="sk-line" style="width:30%"></div></td>
      <td><div class="sk-line" style="width:50%"></div></td>
    </tr>`).join('');
  if (infoEl) infoEl.textContent = 'Loading…';

  try {
    const data = await fetchAttendanceByDate(dateStr);
    /* handle array, { results }, { items }, { data } wrapper shapes */
    if (Array.isArray(data))               _allRecords = data;
    else if (Array.isArray(data?.results)) _allRecords = data.results;
    else if (Array.isArray(data?.items))   _allRecords = data.items;
    else if (Array.isArray(data?.data))    _allRecords = data.data;
    else { console.error('[attendance] unexpected response shape:', data); _allRecords = []; }
    _searchQ      = document.getElementById('attendance-search')?.value.trim() || '';
    _statusFilter = document.getElementById('attendance-status-filter')?.value || 'all';
    renderStats();
    applyFilters();
  } catch (e) {
    tbody.innerHTML = `
      <tr>
        <td colspan="7" style="text-align:center;padding:40px;color:var(--red);font-size:14px">
          Failed to load attendance — ${escHtml(e.message)}
        </td>
      </tr>`;
    if (infoEl) infoEl.textContent = '';
  } finally {
    _loading = false;
  }
}

/* ── Inject stats + table card HTML from JS ───────────────────── */
function renderPageShell() {
  const statsWrap = document.getElementById('att-stats-wrap');
  const cardWrap  = document.getElementById('att-card-wrap');
  if (!statsWrap || !cardWrap) return;

  statsWrap.innerHTML = `
    <div class="stat-grid" style="margin-bottom:20px;grid-template-columns:repeat(5,1fr)">
      <div class="stat-card">
        <div class="stat-icon green">
          <svg width="24" height="24" viewBox="0 0 20 20" fill="none" stroke="#004F4F" stroke-width="1.5"><path d="M4 10l4 4 8-8"/></svg>
        </div>
        <div class="stat-body">
          <div class="stat-label">Completed</div>
          <div class="stat-value" id="att-stat-completed">—</div>
          <div class="stat-sub">clocked in &amp; out</div>
        </div>
      </div>
      <div class="stat-card">
        <div class="stat-icon amber">
          <svg width="24" height="24" viewBox="0 0 20 20" fill="none" stroke="#f59f00" stroke-width="1.5"><circle cx="10" cy="10" r="7.5"/><path d="M10 5v5l3 2.5"/></svg>
        </div>
        <div class="stat-body">
          <div class="stat-label">Ongoing</div>
          <div class="stat-value" id="att-stat-ongoing">—</div>
          <div class="stat-sub">clocked in, active</div>
        </div>
      </div>
      <div class="stat-card">
        <div class="stat-icon" style="background:var(--g3)">
          <svg width="24" height="24" viewBox="0 0 20 20" fill="none" stroke="var(--g)" stroke-width="1.5"><circle cx="10" cy="10" r="7.5"/><path d="M10 7v3l2 2"/></svg>
        </div>
        <div class="stat-body">
          <div class="stat-label">Pending clock-in</div>
          <div class="stat-value" id="att-stat-pending">—</div>
          <div class="stat-sub">assigned, not clocked in</div>
        </div>
      </div>
      <div class="stat-card">
        <div class="stat-icon" style="background:#fff0f0">
          <svg width="24" height="24" viewBox="0 0 20 20" fill="none" stroke="#e53e3e" stroke-width="1.5"><circle cx="10" cy="10" r="7.5"/><path d="M7 10h6M10 7v6"/></svg>
        </div>
        <div class="stat-body">
          <div class="stat-label">No show</div>
          <div class="stat-value" id="att-stat-never-clocked-in">—</div>
          <div class="stat-sub">past shift, no clock data</div>
        </div>
      </div>
      <div class="stat-card">
        <div class="stat-icon amber">
          <svg width="24" height="24" viewBox="0 0 20 20" fill="none" stroke="#f59f00" stroke-width="1.5"><circle cx="10" cy="10" r="7.5"/><path d="M10 5v5l3 2.5M7 14l6-8"/></svg>
        </div>
        <div class="stat-body">
          <div class="stat-label">Missed clock out</div>
          <div class="stat-value" id="att-stat-never-clocked-out">—</div>
          <div class="stat-sub">past shift, no clock-out</div>
        </div>
      </div>
    </div>`;

  cardWrap.innerHTML = `
    <div class="card">
      <div class="card-header">
        <div>
          <div class="card-title">Attendance log</div>
          <div class="card-sub" id="attendance-pg-info">Loading…</div>
        </div>
        <button class="btn btn-sm" onclick="window.exportAttendance()"
                style="display:flex;align-items:center;gap:6px;white-space:nowrap">
          <svg width="15" height="15" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
            <path d="M10 3v10M6 9l4 4 4-4"/><rect x="3" y="14" width="14" height="3" rx="1"/>
          </svg>
          Export Excel
        </button>
      </div>
      <div class="search-wrap" style="margin-bottom:16px">
        <div class="search-box">
          <svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><circle cx="6.5" cy="6.5" r="4.5"/><path d="M11 11l3 3"/></svg>
          <input type="text" id="attendance-search" placeholder="Search staff or venue…">
        </div>
        <select id="attendance-status-filter" title="Filter by status" style="width:200px"
                onchange="window.filterAttendanceStatus(this.value)">
          <option value="all">All statuses</option>
          <option value="completed">Completed</option>
          <option value="ongoing">Ongoing</option>
          <option value="pending-clockin">Pending clock-in</option>
          <option value="never-clocked-in">No show</option>
          <option value="never-clocked-out">Missed clock out</option>
          <option value="declined">Declined</option>
        </select>
      </div>
      <div style="display:flex;align-items:center;gap:6px;margin-bottom:4px">
        <button class="tab-scroll-arrow"
          onclick="document.getElementById('att-table-scroll').scrollBy({left:-300,behavior:'smooth'})">
          <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
        </button>
        <div id="att-table-scroll"
             style="flex:1;overflow-x:auto;scrollbar-width:thin;scrollbar-color:var(--border) transparent">
          <table style="min-width:760px;width:100%;table-layout:auto">
            <thead>
              <tr>
                <th style="min-width:240px;white-space:nowrap">Staff</th>
                <th style="min-width:170px;white-space:nowrap">Venue</th>
                <th style="min-width:120px;white-space:nowrap">Shift time</th>
                <th style="min-width:90px;white-space:nowrap">Clock in</th>
                <th style="min-width:90px;white-space:nowrap">Clock out</th>
                <th style="min-width:80px;white-space:nowrap">Duration</th>
                <th style="min-width:130px;white-space:nowrap">Status</th>
              </tr>
            </thead>
            <tbody id="attendance-table-body"></tbody>
          </table>
        </div>
        <button class="tab-scroll-arrow"
          onclick="document.getElementById('att-table-scroll').scrollBy({left:300,behavior:'smooth'})">
          <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
        </button>
      </div>
    </div>`;

  /* wire search input after injecting */
  document.getElementById('attendance-search')
    ?.addEventListener('input', () => {
      _searchQ = (document.getElementById('attendance-search')?.value || '').trim();
      applyFilters();
    });
}

/* ── Public entry point ───────────────────────────────────────── */
export function renderAttendance(initialView = 'attendance') {
  _loading    = false;
  _locationFailuresInitialized = false;
  const today = new Date();
  _activeDate = toDateStr(today);
  _dateRange  = buildDateRange(today);
  renderDateTabs();
  renderPageShell();
  showAttendanceView(initialView);
}

export function showAttendanceView(view) {
  const showExceptions = view === 'location-exceptions';
  const attendanceView = document.getElementById('attendance-view');
  const exceptionsView = document.getElementById('location-exceptions-view');
  if (!attendanceView || !exceptionsView) return;

  attendanceView.style.display = showExceptions ? 'none' : '';
  exceptionsView.style.display = showExceptions ? '' : 'none';
  document.querySelectorAll('[data-attendance-view]').forEach(button => {
    const active = button.dataset.attendanceView === view;
    button.classList.toggle('active', active);
    button.setAttribute('aria-selected', String(active));
  });

  if (showExceptions) {
    if (!_locationFailuresInitialized) {
      initLocationFailures();
      _locationFailuresInitialized = true;
    }
    return;
  }

  if (_activeDate) fetchAndRender(_activeDate);
}

window.showAttendanceView = showAttendanceView;

export function filterAttendance() {
  _searchQ = (document.getElementById('attendance-search')?.value || '').trim();
  applyFilters();
}

export function filterAttendanceStatus(val) {
  _statusFilter = val;
  applyFilters();
}
