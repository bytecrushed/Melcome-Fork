import { fetchAttendanceByDate } from '../api/attendance-api.js';
import { API_BASE } from '../config.js';
import { parseUKDate } from '../utils.js';
import { animateWorkflowTabSlider } from '../animations.js';
import { initLocationFailures } from './location-failures.js';
import { renderMonthDaySelector } from '../date-selectors.js';

let _activeDate   = null;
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

function fmtTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', hour12: false }) : '—';
}

function calcDuration(inIso, outIso) {
  if (!inIso || !outIso) return '—';
  const inDt = parseUKDate(inIso);
  const outDt = parseUKDate(outIso);
  if (!inDt || !outDt) return '—';
  const diff = (outDt - inDt) / 3600000;
  return diff >= 0 ? `${diff.toFixed(1)} h` : '—';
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

/* ── Month/day selector ──────────────────────────────────────── */
function renderDateSelector() {
  const container = document.getElementById('attendance-date-selector');
  if (!container) return;

  renderMonthDaySelector(container, _activeDate, date => {
    _activeDate = date;
    renderDateSelector();
    fetchAndRender(date);
  }, 'attendance-date');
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
  renderTiles();
}

/* ── Tiles + detail popup ─────────────────────────────────────── */
function renderTiles() {
  const grid   = document.getElementById('attendance-tile-grid');
  const infoEl = document.getElementById('attendance-pg-info');
  if (!grid) return;

  if (!_filtered.length) {
    grid.innerHTML = `
      <div class="tile-empty">
        <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"
             stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px;opacity:.5">
          <circle cx="12" cy="8" r="4"/><path d="M4 20c0-4 3.6-7 8-7s8 3 8 7"/>
        </svg>
        <div>No attendance records for this day</div>
      </div>`;
    if (infoEl) infoEl.textContent = 'No records';
    return;
  }

  grid.innerHTML = _filtered.map((r, idx) => tileHTML(r, idx)).join('');

  const total = _filtered.length;
  if (infoEl) infoEl.textContent = `${total} record${total !== 1 ? 's' : ''}`;
}

function tileHTML(r, idx) {
  const startDt = r.start ? parseUKDate(r.start) : null;
  const endDt   = r.end   ? parseUKDate(r.end)   : null;
  const shiftTimeStr = (startDt && endDt) ? `${fmtTime(r.start)} – ${fmtTime(r.end)}` : '—';
  const clockIn  = fmtTime(r.clock_in_time);
  const clockOut = fmtTime(r.clock_out_time);

  return `
    <div class="record-tile" onclick="window.openAttendanceDetail(${idx})" role="button" tabindex="0">
      <div class="record-tile-head">
        <div class="record-tile-identity">
          ${avatarEl(r, 36)}
          <div style="min-width:0">
            <div class="record-tile-title">${escHtml(r.full_name || '—')}</div>
            <div class="record-tile-sub">${escHtml(r.staff_id || 'Staff')}</div>
          </div>
        </div>
        ${statusPill(r)}
      </div>
      <div class="record-tile-meta">
        <div class="record-tile-row">
          <span class="record-tile-label">Venue</span>
          <span class="record-tile-val">${escHtml(r.place_name || '—')}</span>
        </div>
        <div class="record-tile-row">
          <span class="record-tile-label">Shift</span>
          <span class="record-tile-val">${shiftTimeStr}</span>
        </div>
        <div class="record-tile-row">
          <span class="record-tile-label">Clock in / out</span>
          <span class="record-tile-val">${clockIn} · ${clockOut}</span>
        </div>
      </div>
      <div class="record-tile-footer">
        <span class="record-tile-label">${calcDuration(r.clock_in_time, r.clock_out_time) !== '—' ? `Duration: ${calcDuration(r.clock_in_time, r.clock_out_time)}` : ''}</span>
        <span class="record-tile-hint">Details →</span>
      </div>
    </div>`;
}

window.openAttendanceDetail = function(idx) {
  const r = _filtered[idx];
  if (!r) return;
  const panel = document.getElementById('record-detail-content');
  if (!panel || !window.openRecordDetail) return;

  const startDt = r.start ? parseUKDate(r.start) : null;
  const endDt   = r.end   ? parseUKDate(r.end)   : null;
  const shiftTimeStr = (startDt && endDt) ? `${fmtTime(r.start)} – ${fmtTime(r.end)}` : '—';
  const shiftDateStr = startDt
    ? startDt.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' })
    : (_activeDate || '—');

  const fields = [
    ['Venue',      r.place_name || '—'],
    ['Company',    r.company || '—'],
    ['Shift date', shiftDateStr],
    ['Shift time', shiftTimeStr],
    ['Clock in',   fmtTime(r.clock_in_time)],
    ['Clock out',  fmtTime(r.clock_out_time)],
    ['Duration',   calcDuration(r.clock_in_time, r.clock_out_time)],
  ];

  panel.innerHTML = `
    <div class="card" style="margin-bottom:16px">
      <div style="display:flex;align-items:center;gap:14px;flex-wrap:wrap">
        ${avatarEl(r, 48)}
        <div style="flex:1;min-width:0">
          <div style="font-size:18px;font-weight:700;color:var(--text)">${escHtml(r.full_name || '—')}</div>
          ${r.staff_id ? `<div style="font-size:13px;color:var(--text-3);margin-top:2px">${escHtml(r.staff_id)}</div>` : ''}
        </div>
        <div>${statusPill(r)}</div>
      </div>
    </div>
    <div class="tile-detail-grid">
      ${fields.map(([label, value]) => `
        <div class="tile-detail-item">
          <div class="tile-detail-label">${label}</div>
          <div class="tile-detail-value">${escHtml(value)}</div>
        </div>`).join('')}
    </div>`;

  window.openRecordDetail('Attendance details');
};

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

/* ── Fetch + render ───────────────────────────────────────────── */
async function fetchAndRender(dateStr) {
  if (_loading) return;
  _loading = true;

  const grid   = document.getElementById('attendance-tile-grid');
  const infoEl = document.getElementById('attendance-pg-info');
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
    const data = await fetchAttendanceByDate(dateStr);
    /* handle array, { results }, { items }, { data } wrapper shapes */
    if (Array.isArray(data))               _allRecords = data;
    else if (Array.isArray(data?.results)) _allRecords = data.results;
    else if (Array.isArray(data?.items))   _allRecords = data.items;
    else if (Array.isArray(data?.data))    _allRecords = data.data;
    else { console.error('[attendance] unexpected response shape:', data); _allRecords = []; }
    _allRecords = _allRecords.filter(r => !/^cancell?ed$/i.test(String(r?.shift_status || r?.status || '').trim()));
    _searchQ      = document.getElementById('attendance-search')?.value.trim() || '';
    _statusFilter = document.getElementById('attendance-status-filter')?.value || 'all';
    applyFilters();
  } catch (e) {
    grid.innerHTML = `<div class="tile-error">Failed to load attendance — ${escHtml(e.message)}</div>`;
    if (infoEl) infoEl.textContent = '';
  } finally {
    _loading = false;
  }
}

/* ── Inject the attendance tile card ──────────────────────────── */
function renderPageShell() {
  const cardWrap  = document.getElementById('att-card-wrap');
  if (!cardWrap) return;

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
      <div class="filter-bar">
        <div class="search-box">
          <svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><circle cx="6.5" cy="6.5" r="4.5"/><path d="M11 11l3 3"/></svg>
          <input type="text" id="attendance-search" placeholder="Search staff or venue…">
        </div>
        <select id="attendance-status-filter" title="Filter by status"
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
      <div id="attendance-tile-grid" class="tile-grid"></div>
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
  renderDateSelector();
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
  animateWorkflowTabSlider(document.querySelector('.ops-workflow-tabs[aria-label="Attendance views"]'));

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
