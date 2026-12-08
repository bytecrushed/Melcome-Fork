import { fetchShiftsByDate } from '../api/shifts-api.js';
import { pill, parseUKDate } from '../utils.js';

const DAY_NAMES   = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

const RANGE_BEFORE = 45;   // days to the left of the active date
const RANGE_AFTER  = 60;   // days to the right of the active date

let _activeDate   = null;
let _dateRange    = [];
let _loading      = false;
let _currentPage  = 1;
let _hasNextPage  = false;
let _loadingMore  = false;
let _totalShifts  = 0;
let _allResults   = [];
const PAGE_SIZE   = 10;
let _scrollObserver = null;

/* ── Entry point — called by navigate('shifts') ───────────────── */
export function renderShifts() {
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }
  const today = new Date();
  _activeDate = toDateStr(today);
  _dateRange  = buildDateRange(today);
  renderDateTabs();
  fetchAndRenderShifts(_activeDate);
}

/* ── Date helpers ─────────────────────────────────────────────── */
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

function fmtTime(dt) {
  if (!dt) return '—';
  return dt.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true });
}

function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

function scrollActiveTabIntoView() {
  const row    = document.getElementById('shift-tabs-scroll');
  const active = row?.querySelector('.shift-date-tab.active');
  if (!row || !active) return;
  const offset = active.offsetLeft - (row.clientWidth / 2) + (active.offsetWidth / 2);
  row.scrollLeft = offset;
}

/* ── Date tabs ────────────────────────────────────────────────── */
function renderDateTabs() {
  const container = document.getElementById('shift-date-tabs');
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
      <input type="date" id="shift-date-picker" value="${_activeDate}"
             onclick="this.showPicker()"
             style="padding:6px 10px;border-radius:8px;border:1.5px solid var(--border);
                    font-size:13px;color:var(--text);background:#fff;cursor:pointer">
    </div>
    <div style="display:flex;align-items:center;gap:4px">
      <button class="tab-scroll-arrow" onclick="document.getElementById('shift-tabs-scroll').scrollBy({left:-240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
      </button>
      <div class="shift-tabs-row" id="shift-tabs-scroll" style="flex:1">
        ${_dateRange.map(d => {
          const ds       = toDateStr(d);
          const isToday  = ds === todayStr;
          const isActive = ds === _activeDate;
          return `<button
            class="shift-date-tab${isActive ? ' active' : ''}${isToday ? ' today' : ''}"
            data-date="${ds}"
            onclick="window._shiftSetDate('${ds}')">
            <span class="sdt-day">${DAY_NAMES[d.getDay()]}</span>
            <span class="sdt-num">${d.getDate()}</span>
            <span class="sdt-month">${MONTH_NAMES[d.getMonth()]} ${d.getFullYear()}</span>
            ${isToday ? '<span class="sdt-today">Today</span>' : ''}
          </button>`;
        }).join('')}
      </div>
      <button class="tab-scroll-arrow" onclick="document.getElementById('shift-tabs-scroll').scrollBy({left:240,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>`;

  /* wire calendar picker */
  document.getElementById('shift-date-picker')?.addEventListener('change', e => {
    const ds = e.target.value;
    if (!ds) return;
    _activeDate = ds;
    _dateRange  = buildDateRange(new Date(ds + 'T00:00:00'));
    renderDateTabs();
    fetchAndRenderShifts(ds);
  });

  requestAnimationFrame(scrollActiveTabIntoView);
}

/* ── Public: refresh the currently visible date ───────────────── */
export function refreshCurrentShifts() {
  if (_activeDate) fetchAndRenderShifts(_activeDate);
}

/* exposed so inline onclick in rendered HTML can call it */
window._shiftSetDate = function(dateStr) {
  _activeDate = dateStr;
  const picker = document.getElementById('shift-date-picker');
  if (picker) picker.value = dateStr;
  renderDateTabs();
  fetchAndRenderShifts(dateStr);
};

/* ── Infinite scroll ──────────────────────────────────────────── */
function _setupInfiniteScroll() {
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }
  const sentinel = document.getElementById('shifts-scroll-sentinel');
  if (!sentinel) return;
  _scrollObserver = new IntersectionObserver(entries => {
    if (entries[0].isIntersecting && _hasNextPage && !_loadingMore) {
      _loadMoreShifts();
    }
  }, { rootMargin: '200px' });
  _scrollObserver.observe(sentinel);
}

async function _loadMoreShifts() {
  if (_loadingMore || !_hasNextPage) return;
  _loadingMore = true;
  const tbody   = document.getElementById('shifts-table-body');
  const spinner = document.getElementById('shifts-load-more-spinner');
  if (spinner) spinner.style.display = '';
  try {
    _currentPage++;
    const data    = await fetchShiftsByDate(_activeDate, _currentPage, PAGE_SIZE);
    const results = Array.isArray(data) ? data : (data?.results ?? data?.items ?? []);
    _hasNextPage  = !!(data?.next);
    _allResults   = _allResults.concat(results);
    if (tbody && results.length) {
      tbody.insertAdjacentHTML('beforeend', results.map(shiftRowHTML).join(''));
    }
  } catch (_) {
    _hasNextPage = false;
  } finally {
    _loadingMore = false;
    if (spinner) spinner.style.display = 'none';
  }
}

/* ── Fetch + render ───────────────────────────────────────────── */
async function fetchAndRenderShifts(dateStr) {
  if (_loading) return;
  _loading     = true;
  _currentPage = 1;
  _hasNextPage = false;
  _allResults  = [];
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }

  const tbody  = document.getElementById('shifts-table-body');
  const infoEl = document.getElementById('shifts-pg-info');
  if (!tbody) { _loading = false; return; }

  tbody.innerHTML = Array(3).fill(`
    <tr>
      <td><div class="sk-line" style="width:70%"></div></td>
      <td><div class="sk-line" style="width:55%"></div></td>
      <td style="text-align:center"><div class="sk-line" style="width:30%;margin:auto"></div></td>
      <td><div class="sk-line" style="width:60%"></div></td>
      <td><div class="sk-line" style="width:80%"></div></td>
    </tr>`).join('');

  try {
    const data    = await fetchShiftsByDate(dateStr, 1, PAGE_SIZE);
    const results = Array.isArray(data) ? data : (data?.results ?? data?.items ?? []);
    _hasNextPage  = !!(data?.next);
    _totalShifts  = data?.total ?? results.length;
    _allResults   = results;

    if (infoEl) {
      infoEl.textContent = _totalShifts
        ? `${_totalShifts} shift${_totalShifts === 1 ? '' : 's'} on this day`
        : 'No shifts on this day';
    }

    if (!results.length) {
      tbody.innerHTML = `
        <tr>
          <td colspan="5" style="text-align:center;padding:52px 24px">
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.5"
                 stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 14px">
              <rect x="3" y="4" width="18" height="18" rx="2"/>
              <path d="M8 2v4M16 2v4M3 10h18"/>
            </svg>
            <div style="color:var(--text-3);font-size:15px">No shifts scheduled for this day</div>
          </td>
        </tr>`;
    } else {
      tbody.innerHTML = results.map(shiftRowHTML).join('');
      if (_hasNextPage) _setupInfiniteScroll();
    }
  } catch (e) {
    tbody.innerHTML = `
      <tr>
        <td colspan="5" style="text-align:center;padding:32px;color:var(--red)">
          Failed to load shifts — ${escHtml(e.message)}
        </td>
      </tr>`;
    if (infoEl) infoEl.textContent = '';
  } finally {
    _loading = false;
  }
}

/* ── Row HTML ─────────────────────────────────────────────────── */
function shiftRowHTML(s) {
  const now         = new Date();
  const startDt     = parseUKDate(s.start);
  const endDt       = parseUKDate(s.end);
  const isCancelled = s.status === 'cancelled' || s.status === 'Cancelled';
  const isOngoing   = !isCancelled && startDt && endDt && startDt <= now && now <= endDt;
  const isPast      = !isCancelled && endDt && endDt < now;

  let dateStr = '—';
  if (startDt) {
    const startStr = startDt.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' });
    if (endDt) {
      const endStr = endDt.toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' });
      dateStr = (startStr === endStr) ? startStr : `${startStr} – ${endStr}`;
    } else {
      dateStr = startStr;
    }
  }
  const timeStr = startDt && endDt ? `${fmtTime(startDt)} – ${fmtTime(endDt)}` : '—';

  const statusPill = isCancelled ? `<span class="pill pill-red">Cancelled</span>`
    : isOngoing                  ? `<span class="pill pill-amber">Ongoing</span>`
    : isPast                     ? `<span class="pill pill-gray">Completed</span>`
    :                              `<span class="pill pill-green">Upcoming</span>`;

  const assignBtn = (isPast || isCancelled)
    ? `<button class="btn btn-sm" disabled style="opacity:.4;cursor:not-allowed"
         title="${isCancelled ? 'Shift is cancelled' : 'Shift has ended'}">Assign</button>`
    : `<button class="btn btn-sm btn-primary"
         onclick="event.stopPropagation();window.openAssignModal(${s.id},${JSON.stringify(s.place_name||'').replace(/"/g,'&quot;')})"
       >Assign</button>`;

  const editBtn = (isPast || isCancelled)
    ? `<button class="btn btn-sm" disabled style="opacity:.4;cursor:not-allowed"
         title="${isCancelled ? 'Shift is cancelled' : 'Cannot edit a past shift'}">Edit</button>`
    : `<button class="btn btn-sm" onclick="event.stopPropagation();window.openEditShiftModal(${s.id})">Edit</button>`;

  return `
    <tr onclick="event.target.closest('button') || window.openShiftDetail(${s.id})"
        style="cursor:pointer">
      <td>
        <div style="font-weight:600;font-size:15px">${escHtml(s.place_name)}</div>
        <div style="font-size:13px;color:var(--text-3);margin-top:2px">${escHtml(s.company || '')}</div>
      </td>
      <td style="font-size:14px;color:var(--text-2)">${escHtml(s.postcode || '—')}</td>
      <td style="font-size:13px;color:var(--text-2)">
        <div>${dateStr}</div>
        <div style="color:var(--text-3);margin-top:2px">${timeStr}</div>
      </td>
      <td>${statusPill}</td>
      <td>
        <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
          ${assignBtn}
          ${editBtn}
        </div>
      </td>
    </tr>`;
}
