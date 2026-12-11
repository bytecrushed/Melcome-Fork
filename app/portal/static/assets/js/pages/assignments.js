import { fetchAssignmentsByDate, fetchAssignmentDetail,
         unassignStaff, clockInJSON, clockOutJSON }   from '../api/shifts-api.js';
import { fetchUserById }                            from '../api/staff-api.js';
import { showConfirm, showSuccess }                 from '../ui.js';
import { pill, parseUKDate }                        from '../utils.js';
import { API_BASE }                                 from '../config.js';

const DAY_NAMES   = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

const RANGE_BEFORE = 45;
const RANGE_AFTER  = 60;

let _allAssignments = [];
let _searchQ        = '';
let _statusFilter   = 'all';
let _totalAssignments = 0;
let _activeDate     = '';
let _dateRange      = [];
let _currentDetail  = null;
let _currentPage    = 1;
let _hasNextPage    = false;
let _loadingMore    = false;
const PAGE_SIZE     = 50;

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

/* Normalise both flat (production) and nested (legacy docs) API shapes */
function normalise(a) {
  const apiUser  = a.user  || {};
  const apiShift = a.shift || {};

  /* ISO start/end — production API returns flat a.start / a.end */
  const startISO = a.start      ?? apiShift.start      ?? null;
  const endISO   = a.end        ?? apiShift.end        ?? null;

  /* Synthesize attendance object from flat clock fields or nested attendance */
  const attendance = a.attendance ?? (
    (a.clock_in_time || a.clock_out_time)
      ? { clock_in_time:  a.clock_in_time  ?? null,
          clock_out_time: a.clock_out_time ?? null,
          clock_in_lat:   a.clock_in_lat   ?? null,
          clock_in_lon:   a.clock_in_lon   ?? null,
          clock_out_lat:  a.clock_out_lat  ?? null,
          clock_out_lon:  a.clock_out_lon  ?? null }
      : null
  );

  return {
    id:         a.id         ?? a.assignment_id,
    shift_id:   a.shift_id   ?? apiShift.id,
    /* shift_assignment_status is the real status in the production API */
    status:     a.shift_assignment_status ?? a.status ?? attendance?.status ?? null,
    response:   a.response   ?? null,
    place_name: a.place_name ?? apiShift.place_name ?? '—',
    picture:    a.picture    ?? apiShift.picture    ?? null,  /* venue/shift photo */
    company:    a.company    ?? apiShift.company    ?? null,
    postcode:   a.postcode   ?? apiShift.postcode   ?? null,
    latitude:   a.latitude   ?? apiShift.latitude   ?? null,
    longitude:  a.longitude  ?? apiShift.longitude  ?? null,
    start_iso:  startISO,
    end_iso:    endISO,
    /* keep separate date/time as fallback for older API shapes */
    date:       a.date       ?? apiShift.date       ?? (startISO ? startISO.slice(0, 10) : null),
    start_time: a.start_time ?? apiShift.start_time ?? null,
    end_time:   a.end_time   ?? apiShift.end_time   ?? null,
    full_name:  a.full_name  ?? apiUser.full_name   ?? null,
    first_name: a.first_name ?? apiUser.first_name  ?? null,
    last_name:  a.last_name  ?? apiUser.last_name   ?? null,
    profile_pic: a.profile_pic ?? apiUser.profile_pic ?? null,
    staff_id:   a.staff_id   ?? apiUser.staff_id    ?? null,
    user_id:    a.user_id    ?? apiUser.id           ?? null,
    attendance,
  };
}

/* Returns display name — full_name > first+last > staff_id > null */
function staffName(a) {
  if (a.full_name)  return a.full_name.trim();
  const fn = (a.first_name || '').trim();
  const ln = (a.last_name  || '').trim();
  const joined = [fn, ln].filter(Boolean).join(' ');
  return joined || a.staff_id || null;
}

function fmtTime(t) {
  if (!t) return '—';
  const parts = t.split(':');
  if (parts.length < 2) return t;
  let hour = parseInt(parts[0], 10);
  const minute = parts[1].padStart(2, '0');
  if (isNaN(hour)) return t;
  const ampm = hour >= 12 ? 'PM' : 'AM';
  hour = hour % 12;
  hour = hour ? hour : 12;
  return `${String(hour).padStart(2, '0')}:${minute} ${ampm}`;
}

function fmtClock(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true }) : '—';
}

function fmtDateTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  if (!d) return '—';
  const date = d.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' });
  const time = d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true });
  return `${date}, ${time}`;
}

function getDerivedStatus(a) {
  const hasIn    = !!a.attendance?.clock_in_time;
  const hasOut   = !!a.attendance?.clock_out_time;
  let isPast     = false;
  
  if (a.end_iso) {
    const end = parseUKDate(a.end_iso);
    isPast = end && end < new Date();
  } else if (a.date && a.end_time) {
    const end = parseUKDate(`${a.date}T${a.end_time}`);
    isPast = end && end < new Date();
  }

  const baseStatus = a.status || 'pending';
  
  if (baseStatus === 'cancelled' || baseStatus === 'Cancelled') return 'Cancelled';
  if (baseStatus === 'declined' || baseStatus === 'Declined')  return 'Declined';
  
  if (hasIn && hasOut)  return 'Completed';
  if (hasIn && !hasOut) return isPast ? 'Missed clock out' : 'Ongoing';
  if (!hasIn && isPast) return 'No show';
  
  return baseStatus;
}

function avatarDiv(label, size = 40) {
  const ini = label
    ? label.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase()
    : '?';
  return `<div style="width:${size}px;height:${size}px;border-radius:50%;background:var(--g3);
                       display:flex;align-items:center;justify-content:center;
                       font-size:${Math.round(size * 0.35)}px;font-weight:700;
                       color:var(--g);flex-shrink:0">${ini}</div>`;
}

/* Extract userId from any shape the detail API might return */
function extractUserId(data) {
  return data?.staff_user?.user_id
    ?? data?.user?.id
    ?? data?.user_id
    ?? data?.assigned_users?.[0]?.user_id
    ?? null;
}

/* Extract shift lat/lon from detail response */
function extractCoords(data) {
  const lat = data?.shift?.latitude  ?? data?.latitude  ?? '0';
  const lon = data?.shift?.longitude ?? data?.longitude ?? '0';
  return { lat, lon };
}

function scrollActiveTabIntoView() {
  const row    = document.getElementById('assign-tabs-scroll');
  const active = row?.querySelector('.shift-date-tab.active');
  if (!row || !active) return;
  const offset = active.offsetLeft - (row.clientWidth / 2) + (active.offsetWidth / 2);
  row.scrollLeft = offset;
}

/* ── List / Detail toggle ─────────────────────────────────────── */
function showListView() {
  const lv = document.getElementById('assign-list-view');
  const dv = document.getElementById('assign-detail-view');
  if (lv) lv.style.display = '';
  if (dv) dv.style.display = 'none';
}

function showDetailView() {
  const lv = document.getElementById('assign-list-view');
  const dv = document.getElementById('assign-detail-view');
  if (lv) lv.style.display = 'none';
  if (dv) dv.style.display = 'block';
}

/* ── Date tabs ────────────────────────────────────────────────── */
function renderDateTabs() {
  const container = document.getElementById('assign-date-tabs');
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
      <input type="date" id="assign-date-picker" value="${_activeDate}"
             onclick="this.showPicker()"
             style="padding:6px 10px;border-radius:8px;border:1.5px solid var(--border);
                    font-size:13px;color:var(--text);background:#fff;cursor:pointer">
    </div>
    <div style="display:flex;align-items:center;gap:4px">
      <button class="tab-scroll-arrow" onclick="document.getElementById('assign-tabs-scroll').scrollBy({left:-240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
      </button>
      <div class="shift-tabs-row" id="assign-tabs-scroll" style="flex:1">
        ${_dateRange.map(d => {
          const ds       = toDateStr(d);
          const isToday  = ds === todayStr;
          const isActive = ds === _activeDate;
          return `<button
            class="shift-date-tab${isActive ? ' active' : ''}${isToday ? ' today' : ''}"
            data-date="${ds}"
            onclick="window._assignSetDate('${ds}')">
            <span class="sdt-day">${DAY_NAMES[d.getDay()]}</span>
            <span class="sdt-num">${d.getDate()}</span>
            <span class="sdt-month">${MONTH_NAMES[d.getMonth()]} ${d.getFullYear()}</span>
            ${isToday ? '<span class="sdt-today">Today</span>' : ''}
          </button>`;
        }).join('')}
      </div>
      <button class="tab-scroll-arrow" onclick="document.getElementById('assign-tabs-scroll').scrollBy({left:240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>`;

  document.getElementById('assign-date-picker')?.addEventListener('change', e => {
    const ds = e.target.value;
    if (!ds) return;
    _activeDate = ds;
    _searchQ    = '';
    const searchEl = document.getElementById('assignments-search');
    if (searchEl) searchEl.value = '';
    _dateRange = buildDateRange(new Date(ds + 'T00:00:00'));
    renderDateTabs();
    fetchAndRenderAssignments(ds);
  });

  requestAnimationFrame(scrollActiveTabIntoView);
}

/* ── List row HTML ────────────────────────────────────────────── */
function rowHTML(a) {
  const name       = staffName(a);
  const display    = name || (a.user_id ? `User #${a.user_id}` : 'Unknown');
  const displayArg = JSON.stringify(display).replace(/"/g, '&quot;');
  const ini        = display.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase() || '?';
  const endDtParsed = a.end_iso ? parseUKDate(a.end_iso) : null;
  const isPast     = endDtParsed ? endDtParsed < new Date() : false;
  const isCancelled = a.status === 'cancelled' || a.status === 'Cancelled';

  /* Sub-line: staff_id if available, else user ID */
  const sId  = a.staff_id || '';
  const role = sId.toUpperCase().startsWith('GUARD') ? 'Guard' : 'Staff';
  let subText;
  if (sId)            subText = `${role} · ${escHtml(sId)}`;
  else if (a.user_id) subText = `Staff · #${a.user_id}`;
  else                subText = `Ref #${a.id}`;
  const subLine = `<div style="font-size:11px;color:var(--text-3);margin-top:1px">${subText}</div>`;

  /* Date & time from ISO strings (handles timezone correctly) */
  const startDt = a.start_iso ? parseUKDate(a.start_iso) : null;
  const endDt   = a.end_iso   ? parseUKDate(a.end_iso)   : null;
  
  let dateStr = '—';
  const start = startDt || (a.date ? parseUKDate(a.date + 'T00:00:00') : null);
  if (start) {
    const startStr = start.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' });
    if (endDt) {
      const endStr = endDt.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' });
      dateStr = (startStr === endStr) ? startStr : `${startStr} – ${endStr}`;
    } else {
      dateStr = startStr;
    }
  }
  const startT  = startDt
    ? startDt.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true })
    : fmtTime(a.start_time);
  const endT    = endDt
    ? endDt.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true })
    : fmtTime(a.end_time);
  const timeStr = (startT !== '—' || endT !== '—') ? `${startT} – ${endT}` : '—';

  /* Status pill uses derived status */
  const statusPill = pill(getDerivedStatus(a));

  /* Staff avatar — use profile_pic path or download endpoint as fallback */
  const picUrl = a.profile_pic
    ? `${API_BASE}/${a.profile_pic}`
    : (a.user_id ? `${API_BASE}/users/download/profile_pic/${a.user_id}` : null);
  const avatarEl = picUrl
    ? `<img src="${picUrl}" alt="${escHtml(display)}"
            style="width:36px;height:36px;border-radius:50%;object-fit:cover;border:2px solid #c8e6cf;flex-shrink:0"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">`
    : '';
  const iniEl = `<div style="width:36px;height:36px;border-radius:50%;background:var(--g3);
                              color:var(--g);display:${picUrl ? 'none' : 'flex'};
                              align-items:center;justify-content:center;
                              font-size:13px;font-weight:700;flex-shrink:0">${ini}</div>`;

  /* Venue thumbnail from picture field */
  const venueThumb = a.picture
    ? `<img src="${API_BASE}/${escHtml(a.picture)}"
            alt="${escHtml(a.place_name || '')}"
            style="width:32px;height:32px;border-radius:6px;object-fit:cover;flex-shrink:0;border:1px solid var(--border)"
            onerror="this.style.display='none'">`
    : '';

  return `
    <tr style="cursor:pointer"
        onclick="event.target.closest('button') || window.openAssignmentDetail(${a.id}, ${a.shift_id})">
      <td>
        <div style="display:flex;align-items:center;gap:10px">
          ${avatarEl}${iniEl}
          <div>
            <div style="font-weight:500;font-size:14px">${escHtml(display)}</div>
            ${subLine}
          </div>
        </div>
      </td>
      <td>
        <div style="display:flex;align-items:center;gap:8px">
          ${venueThumb}
          <div>
            <div style="font-weight:500;font-size:14px">${escHtml(a.place_name || '—')}</div>
            <div style="font-size:12px;color:var(--text-3);margin-top:2px">${escHtml(a.postcode || '')}</div>
          </div>
        </div>
      </td>
      <td style="font-size:13px;color:var(--text-2)">
        <div>${dateStr}</div>
        <div style="color:var(--text-3);margin-top:2px">${timeStr}</div>
      </td>
      <td>${statusPill}</td>
      <td>
        <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center">
          <button class="btn btn-sm"
                  onclick="event.stopPropagation();window.openAssignmentDetail(${a.id}, ${a.shift_id})">
            View
          </button>
          ${(isPast || isCancelled)
            ? `<button class="btn btn-sm" disabled style="opacity:.4;cursor:not-allowed"
                       title="${isCancelled ? 'Shift is cancelled' : 'Shift has ended'}">Unassign</button>`
            : `<button class="btn btn-sm" style="color:var(--red);border-color:#ffcdd2"
                       onclick="event.stopPropagation();window._revokeAssignment(${Number(a.shift_id)},${Number(a.user_id)},${displayArg})">
                 Unassign
               </button>`}
        </div>
      </td>
    </tr>`;
}

/* ── Render filtered list ─────────────────────────────────────── */
function matchesAssignmentFilters(a) {
  const q = _searchQ.toLowerCase();
  const matchesSearch = !q
    || (staffName(a) || '').toLowerCase().includes(q)
    || (a.place_name || '').toLowerCase().includes(q);
  if (!matchesSearch || _statusFilter === 'all') return matchesSearch;

  const status = getDerivedStatus(a).toLowerCase();
  const terminalStatuses = ['ongoing', 'completed', 'missed clock out', 'no show', 'cancelled', 'declined'];
  return _statusFilter === 'scheduled'
    ? !terminalStatuses.includes(status)
    : status === _statusFilter;
}

function renderFiltered() {
  const tbody  = document.getElementById('assignments-tbody');
  const infoEl = document.getElementById('assignments-info');
  if (!tbody) return;

  const filtered = _allAssignments.filter(matchesAssignmentFilters);
  const hasFilters = !!_searchQ || _statusFilter !== 'all';

  if (infoEl) {
    const total = _totalAssignments;
    infoEl.textContent = `${total} assignment${total !== 1 ? 's' : ''} on this day`;
    if (hasFilters) infoEl.textContent += ` · ${filtered.length} matching loaded`;
  }

  if (!filtered.length) {
    tbody.innerHTML = `
      <tr>
        <td colspan="5" style="text-align:center;padding:56px 24px">
          <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.4"
               stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 14px">
            <circle cx="12" cy="8" r="4"/><path d="M4 20c0-4 3.6-7 8-7s8 3 8 7"/>
          </svg>
          <div style="color:var(--text-3);font-size:15px">${hasFilters ? 'No assignments match these filters' : 'No assignments scheduled for this day'}</div>
          ${hasFilters
            ? `<button class="btn btn-sm" style="margin-top:14px" onclick="window._assignClearFilters()">Clear filters</button>`
            : `<button class="btn btn-sm" style="margin-top:14px" onclick="window.navigate('shifts')">Go to schedule</button>`}
        </td>
      </tr>`;
    return;
  }

  tbody.innerHTML = filtered.map(rowHTML).join('');
}

/* ── Sentinel-based infinite scroll ──────────────────────────── */
let _scrollObserver = null;

function _setupInfiniteScroll() {
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }
  const sentinel = document.getElementById('assignments-scroll-sentinel');
  if (!sentinel) return;
  _scrollObserver = new IntersectionObserver(entries => {
    if (entries[0].isIntersecting && _hasNextPage && !_loadingMore) {
      _loadMoreAssignments();
    }
  }, { rootMargin: '200px' });
  _scrollObserver.observe(sentinel);
}

async function _loadMoreAssignments() {
  if (_loadingMore || !_hasNextPage) return;
  _loadingMore = true;
  const spinner = document.getElementById('assignments-load-more-spinner');
  if (spinner) spinner.style.display = '';
  try {
    _currentPage++;
    const data = await fetchAssignmentsByDate(_activeDate, _currentPage, PAGE_SIZE);
    const raw  = Array.isArray(data) ? data : (data?.items ?? data?.results ?? data?.data ?? []);
    _hasNextPage = !!(data?.next_page);
    const newItems = raw.map(normalise);
    _allAssignments = _allAssignments.concat(newItems);
    _totalAssignments = data?.total ?? _allAssignments.length;
    renderFiltered();
  } catch (_) {
    _hasNextPage = false;
  } finally {
    _loadingMore = false;
    if (spinner) spinner.style.display = 'none';
  }
}

/* ── Fetch + render list for a date ───────────────────────────── */
async function fetchAndRenderAssignments(dateStr) {
  _activeDate   = dateStr;
  _currentPage  = 1;
  _hasNextPage  = false;
  _loadingMore  = false;
  _allAssignments = [];
  _totalAssignments = 0;
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }

  const tbody  = document.getElementById('assignments-tbody');
  const infoEl = document.getElementById('assignments-info');
  if (!tbody) return;

  tbody.innerHTML = Array(3).fill(`
    <tr>
      <td><div class="sk-line" style="width:70%"></div></td>
      <td><div class="sk-line" style="width:55%"></div></td>
      <td><div class="sk-line" style="width:50%"></div></td>
      <td><div class="sk-line" style="width:40%"></div></td>
      <td><div class="sk-line" style="width:30%"></div></td>
    </tr>`).join('');
  if (infoEl) infoEl.textContent = 'Loading…';

  try {
    const data = await fetchAssignmentsByDate(dateStr, 1, PAGE_SIZE);
    const raw  = Array.isArray(data) ? data : (data?.items ?? data?.results ?? data?.data ?? []);
    _hasNextPage = !!(data?.next_page);
    _allAssignments = raw.map(normalise);
    _totalAssignments = data?.total ?? _allAssignments.length;
    renderFiltered();
    if (_hasNextPage) _setupInfiniteScroll();
  } catch (e) {
    _allAssignments = [];
    _totalAssignments = 0;
    tbody.innerHTML = `
      <tr>
        <td colspan="5" style="text-align:center;padding:32px;color:var(--red);font-size:14px">
          Failed to load — ${escHtml(e.message)}
        </td>
      </tr>`;
    if (infoEl) infoEl.textContent = '';
  }
}

/* ── Detail page HTML ─────────────────────────────────────────── */
function buildDetailHTML(data, rowData, userProfile) {
  /*
   * Production detail API shape (GET /shifts/admin/{shiftId}/{assignId}):
   *   root = shift info, data.staff_user = the staff member,
   *   data.user_attendance = clock records, data.staff_assignment_id = assignmentId
   */
  const shift      = data.shift || data;   /* root IS the shift */
  const attendance = data.user_attendance || data.attendance || rowData?.attendance || null;
  const staffUser  = data.staff_user || data.user || data.assigned_users?.[0] || null;

  /* Staff info — prefer userProfile (full fetch), then staff_user, then row data */
  const fullName = userProfile?.full_name || userProfile?.preferred_name
    || staffUser?.full_name || staffName(rowData) || 'Staff member';
  const staffId  = userProfile?.staff_id  || staffUser?.staff_id  || rowData?.staff_id || '';
  const email    = userProfile?.email     || userProfile?.identifier || '';
  const phone    = staffUser?.phone       || userProfile?.phone   || rowData?.phone || '';

  /* IDs needed for clock actions — force to numbers to keep onclick attributes safe */
  const userId   = Number(staffUser?.user_id ?? userProfile?.id ?? rowData?.user_id ?? null) || null;
  const assignId = Number(data.staff_assignment_id ?? data.assignment_id ?? rowData?.id ?? null) || null;

  /* Profile picture — try stored path, fallback to download endpoint */
  const picPath   = userProfile?.profile_pic || staffUser?.profile_pic || rowData?.profile_pic || null;
  const profilePic = picPath
    ? `${API_BASE}/${picPath}`
    : (userId ? `${API_BASE}/users/download/profile_pic/${userId}` : null);

  /* Shift info */
  const placeName   = shift.place_name  || rowData?.place_name  || '—';
  const company     = shift.company     || rowData?.company      || '—';
  const address     = shift.address     || '—';
  const postcode    = shift.postcode    || rowData?.postcode     || '—';
  const description = (shift.description || shift.notes || '').trim() || null;
  const lat = parseFloat(shift.latitude  ?? data?.latitude  ?? rowData?.latitude)  || 0;
  const lon = parseFloat(shift.longitude ?? data?.longitude ?? rowData?.longitude) || 0;

  /* Start/end datetimes */
  let startStr = '—', endStr = '—';
  if (shift.start) {
    startStr = fmtDateTime(shift.start);
    endStr   = fmtDateTime(shift.end);
  } else if (rowData?.start_iso) {
    startStr = fmtDateTime(rowData.start_iso);
    endStr   = fmtDateTime(rowData.end_iso);
  } else if (rowData?.date && rowData?.start_time) {
    startStr = fmtDateTime(`${rowData.date}T${rowData.start_time}`);
    endStr   = fmtDateTime(`${rowData.date}T${rowData.end_time}`);
  }

  /* Attendance */
  const hasClockIn   = !!attendance?.clock_in_time;
  const hasClockOut  = !!attendance?.clock_out_time;
  const clockInTime  = hasClockIn  ? fmtClock(attendance.clock_in_time)  : '—';
  const clockOutTime = hasClockOut ? fmtClock(attendance.clock_out_time) : '—';

  /* Past shift check */
  let shiftIsPast = false;
  if (shift.end) {
    const d = parseUKDate(shift.end);
    if (d) shiftIsPast = d < new Date();
  } else if (rowData?.date && rowData?.end_time) {
    const d = parseUKDate(`${rowData.date}T${rowData.end_time}`);
    if (d) shiftIsPast = d < new Date();
  }

  /* Overall status */
  const synthesizedAssign = {
    attendance: attendance,
    end_iso: shift.end || rowData?.end_iso,
    date: rowData?.date,
    end_time: rowData?.end_time,
    status: data.status || attendance?.status || rowData?.status || 'pending'
  };
  const assignStatus = getDerivedStatus(synthesizedAssign);
  const statusPill   = pill(assignStatus);

  /* Clock buttons */
  const _nameArg = JSON.stringify(fullName || '').replace(/"/g, '&quot;');
  let clockBtn = '';
  if (userId !== null && assignId !== null) {
    if (!hasClockIn && !shiftIsPast) {
      clockBtn = `<button class="btn btn-primary"
                          onclick="window.doClockIn(${assignId},${userId},${lat},${lon},${_nameArg})">
                    Clock in
                  </button>`;
    } else if (hasClockIn && !hasClockOut) {
      /* Always show clock-out if staff is still clocked in, even after shift end */
      clockBtn = `<button class="btn" style="border-color:var(--amber);color:#92400e"
                          onclick="window.doClockOut(${assignId},${userId},${lat},${lon},${_nameArg})">
                    Clock out
                  </button>`;
    }
  }

  /* Unassign */
  const _fullNameArg = JSON.stringify(fullName || '').replace(/"/g, '&quot;');
  const unassignBtn = (userId !== null && !hasClockIn && !shiftIsPast && rowData?.shift_id)
    ? `<button class="btn" style="color:var(--red);border-color:#ffcdd2"
               onclick="window._revokeAssignment(${Number(rowData.shift_id)},${userId},${_fullNameArg})">
         Unassign
       </button>`
    : '';

  /* Avatar — profilePic is already a full URL */
  const pic = profilePic
    ? `<img src="${profilePic}" alt="${escHtml(fullName)}"
            style="width:56px;height:56px;border-radius:50%;object-fit:cover;border:2px solid var(--border);flex-shrink:0"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">
       <div style="display:none">${avatarDiv(fullName, 56)}</div>`
    : avatarDiv(fullName, 56);

  const infoRows = [
    ['Address',  address],
    ['Postcode', postcode],
    ['Start',    startStr],
    ['End',      endStr],
  ];

  return `
    <!-- Back button -->
    <div style="margin-bottom:20px">
      <button class="btn btn-sm" onclick="window.closeAssignmentDetail()">
        <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"
             stroke-linecap="round" style="vertical-align:-2px;margin-right:4px">
          <path d="M10 3L5 8l5 5"/>
        </svg>
        Back to assignments
      </button>
    </div>

    <!-- Staff card -->
    <div class="card" style="margin-bottom:20px">
      <div style="display:flex;align-items:center;gap:16px;flex-wrap:wrap">
        ${pic}
        <div style="flex:1;min-width:0">
          <div style="font-size:20px;font-weight:700;color:var(--text)">${escHtml(fullName)}</div>
          ${staffId ? `<div style="font-size:13px;color:var(--text-3);margin-top:2px">${escHtml(staffId)}</div>` : ''}
          ${email   ? `<div style="font-size:13px;color:var(--text-3)">${escHtml(email)}</div>`   : ''}
        </div>
        <div>${statusPill}</div>
      </div>
    </div>

    <!-- Shift info card -->
    <div class="card" style="margin-bottom:20px">
      <div class="card-header" style="padding-bottom:16px">
        <div>
          <div class="card-title" style="font-size:18px">${escHtml(placeName)}</div>
          <div class="card-sub" style="margin-top:2px">${escHtml(company)}</div>
        </div>
      </div>
      <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:16px">
        ${infoRows.map(([label, value]) => `
          <div>
            <div style="font-size:11.5px;font-weight:600;text-transform:uppercase;letter-spacing:.5px;
                        color:var(--text-3);margin-bottom:3px">${label}</div>
            <div style="font-size:14px;color:var(--text)">${escHtml(value)}</div>
          </div>`).join('')}
      </div>
    </div>

    ${description ? `
    <div class="card" style="margin-bottom:20px">
      <div class="card-header" style="padding-bottom:12px">
        <div class="card-title" style="font-size:15px">Shift notes</div>
      </div>
      <p style="margin:0;font-size:14px;color:var(--text-2);line-height:1.7;white-space:pre-wrap">${escHtml(description)}</p>
    </div>` : ''}

    <!-- Attendance card -->
    <div class="card">
      <div class="card-header" style="padding-bottom:16px">
        <div class="card-title">Attendance</div>
        <div style="display:flex;gap:8px;flex-wrap:wrap">
          ${clockBtn}
          ${unassignBtn}
        </div>
      </div>
      <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:16px">
        <div>
          <div style="font-size:11.5px;font-weight:600;text-transform:uppercase;letter-spacing:.5px;
                      color:var(--text-3);margin-bottom:3px">Clock in</div>
          <div style="font-size:15px;font-weight:600;color:${hasClockIn ? 'var(--g)' : 'var(--text-3)'}">${clockInTime}</div>
        </div>
        <div>
          <div style="font-size:11.5px;font-weight:600;text-transform:uppercase;letter-spacing:.5px;
                      color:var(--text-3);margin-bottom:3px">Clock out</div>
          <div style="font-size:15px;font-weight:600;color:${hasClockOut ? 'var(--g)' : 'var(--text-3)'}">${clockOutTime}</div>
        </div>
        ${(hasClockIn && hasClockOut) ? (() => {
          const diff = (new Date(attendance.clock_out_time) - new Date(attendance.clock_in_time)) / 3600000;
          return `<div>
            <div style="font-size:11.5px;font-weight:600;text-transform:uppercase;letter-spacing:.5px;
                        color:var(--text-3);margin-bottom:3px">Duration</div>
            <div style="font-size:15px;font-weight:600;color:var(--text)">${diff.toFixed(1)} hrs</div>
          </div>`;
        })() : ''}
      </div>
      ${userId === null ? `
      <div style="margin-top:16px;padding:10px 12px;background:#fff8e1;border-radius:8px;
                  font-size:13px;color:#92400e">
        Clock actions unavailable — staff profile not linked. Contact support.
      </div>` : ''}
    </div>`;
}

/* ── Open detail ──────────────────────────────────────────────── */
export async function openAssignmentDetail(assignId, shiftId) {
  const panel = document.getElementById('assign-detail-view');
  if (!panel) return;

  const rowData = _allAssignments.find(a => a.id === assignId) || null;
  _currentDetail = { assignId, shiftId, rowData };

  showDetailView();
  panel.innerHTML = `
    <div style="padding:48px;text-align:center;color:var(--text-3)">
      <div class="sk-line" style="width:40%;margin:0 auto 12px"></div>
      <div class="sk-line" style="width:60%;margin:0 auto 8px"></div>
      <div class="sk-line" style="width:50%;margin:0 auto"></div>
    </div>`;

  try {
    const data = await fetchAssignmentDetail(shiftId, assignId);
    _currentDetail.data = data;

    /* Get userId then fetch full user profile for name / email */
    const userId = extractUserId(data);
    let userProfile = null;
    if (userId) {
      userProfile = await fetchUserById(userId).catch(() => null);
    }

    panel.innerHTML = buildDetailHTML(data, rowData, userProfile);
  } catch (e) {
    /* Graceful fallback — render from list row data only */
    if (rowData) {
      panel.innerHTML = buildDetailHTML({}, rowData, null);
    } else {
      panel.innerHTML = `
        <div style="margin-bottom:16px">
          <button class="btn btn-sm" onclick="window.closeAssignmentDetail()">
            <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"
                 stroke-linecap="round" style="vertical-align:-2px;margin-right:4px"><path d="M10 3L5 8l5 5"/></svg>
            Back to assignments
          </button>
        </div>
        <div class="card" style="padding:40px;text-align:center;color:var(--red)">
          Failed to load assignment — ${escHtml(e.message)}
        </div>`;
    }
  }
}

/* ── Close detail ─────────────────────────────────────────────── */
export function closeAssignmentDetail() {
  showListView();
  _currentDetail = null;
}

/* ── Clock in (from detail page) ──────────────────────────────── */
export function doClockIn(assignId, userId, lat, lon, name) {
  showConfirm({
    title:        'Clock in staff',
    message:      `Record clock-in for ${name || 'this staff member'} now?`,
    confirmLabel: 'Clock in',
    variant:      'primary',
    async onConfirm() {
      try {
        await clockInJSON(assignId, userId, lat, lon);
        showSuccess('Clocked in', 'Staff member has been clocked in.', 'success');
        if (_currentDetail) await openAssignmentDetail(_currentDetail.assignId, _currentDetail.shiftId);
      } catch (e) {
        showSuccess('Clock-in failed', e.message || 'Could not clock in this staff member.', 'warning');
      }
    },
  });
}

/* ── Clock out (from detail page) ─────────────────────────────── */
export function doClockOut(assignId, userId, lat, lon, name) {
  showConfirm({
    title:        'Clock out staff',
    message:      `Record clock-out for ${name || 'this staff member'} now?`,
    confirmLabel: 'Clock out',
    variant:      'warning',
    async onConfirm() {
      try {
        await clockOutJSON(assignId, userId, lat, lon);
        showSuccess('Clocked out', 'Staff member has been clocked out.', 'success');
        if (_currentDetail) await openAssignmentDetail(_currentDetail.assignId, _currentDetail.shiftId);
      } catch (e) {
        showSuccess('Clock-out failed', e.message || 'Could not clock out this staff member.', 'warning');
      }
    },
  });
}

/* ── Quick clock in (from list row — fetches userId on demand) ── */
export async function quickClockIn(shiftId, assignId) {
  try {
    const data  = await fetchAssignmentDetail(shiftId, assignId);
    const userId = extractUserId(data);
    if (!userId) throw new Error('Could not determine user ID for this assignment');
    const { lat, lon } = extractCoords(data);
    await clockInJSON(assignId, userId, parseFloat(lat), parseFloat(lon));
    showSuccess('Clocked in', 'Staff member has been clocked in.', 'success');
    fetchAndRenderAssignments(_activeDate);
  } catch (e) {
    showSuccess('Clock-in failed', e.message || 'Could not clock in this staff member.', 'warning');
  }
}

/* ── Quick clock out (from list row) ──────────────────────────── */
export async function quickClockOut(shiftId, assignId) {
  try {
    const data  = await fetchAssignmentDetail(shiftId, assignId);
    const userId = extractUserId(data);
    if (!userId) throw new Error('Could not determine user ID for this assignment');
    const { lat, lon } = extractCoords(data);
    await clockOutJSON(assignId, userId, parseFloat(lat), parseFloat(lon));
    showSuccess('Clocked out', 'Staff member has been clocked out.', 'success');
    fetchAndRenderAssignments(_activeDate);
  } catch (e) {
    showSuccess('Clock-out failed', e.message || 'Could not clock out this staff member.', 'warning');
  }
}

/* ── Public: refresh list ─────────────────────────────────────── */
export function refreshAssignments() {
  if (_activeDate) fetchAndRenderAssignments(_activeDate);
}

/* ── Init ─────────────────────────────────────────────────────── */
export function initAssignmentsPage() {
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }
  const today = new Date();
  _activeDate = toDateStr(today);
  _dateRange  = buildDateRange(today);
  _searchQ    = '';
  _statusFilter = 'all';

  showListView();
  renderDateTabs();

  window._assignSetDate = function (dateStr) {
    _activeDate = dateStr;
    _searchQ    = '';
    const searchEl = document.getElementById('assignments-search');
    if (searchEl) searchEl.value = '';
    const picker = document.getElementById('assign-date-picker');
    if (picker) picker.value = dateStr;
    renderDateTabs();
    fetchAndRenderAssignments(dateStr);
  };

  const searchEl = document.getElementById('assignments-search');
  if (searchEl) {
    searchEl.value = '';
    searchEl.addEventListener('input', () => {
      _searchQ = searchEl.value.trim();
      renderFiltered();
    });
  }

  const statusFilterEl = document.getElementById('assignments-status-filter');
  if (statusFilterEl) {
    statusFilterEl.value = 'all';
    statusFilterEl.addEventListener('change', () => {
      _statusFilter = statusFilterEl.value;
      renderFiltered();
    });
  }

  window._assignClearFilters = function () {
    _searchQ = '';
    _statusFilter = 'all';
    if (searchEl) searchEl.value = '';
    if (statusFilterEl) statusFilterEl.value = 'all';
    renderFiltered();
  };

  window._revokeAssignment = function (shiftId, assignId, name) {
    showConfirm({
      title:        'Unassign staff member',
      message:      `Remove ${name} from this shift? They will be notified.`,
      confirmLabel: 'Unassign',
      variant:      'warning',
      onConfirm() {
        unassignStaff(shiftId, assignId)
          .then(() => {
            showSuccess('Unassigned', `${name} has been removed from the shift.`, 'success');
            closeAssignmentDetail();
            refreshAssignments();
          })
          .catch(e => showSuccess('Unassign failed', e.message || 'Could not unassign.', 'warning'));
      }
    });
  };

  fetchAndRenderAssignments(_activeDate);
}
