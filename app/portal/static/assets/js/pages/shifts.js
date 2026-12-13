import { fetchShiftsByDate } from '../api/shifts-api.js';
import { pill, parseUKDate } from '../utils.js';
import { renderMonthDaySelector } from '../date-selectors.js';

let _activeDate   = null;
let _loading      = false;
let _currentPage  = 1;
let _hasNextPage  = false;
let _loadingMore  = false;
let _totalShifts  = 0;
let _allResults   = [];
let _searchQ      = '';
let _statusFilter = 'all';
const PAGE_SIZE   = 10;
let _scrollObserver = null;

/* ── Entry point — called by navigate('shifts') ───────────────── */
export function renderShifts() {
  if (_scrollObserver) { _scrollObserver.disconnect(); _scrollObserver = null; }
  const today = new Date();
  _activeDate   = toDateStr(today);
  _searchQ      = '';
  _statusFilter = 'all';
  wireShiftFilters();
  renderDateSelector();
  fetchAndRenderShifts(_activeDate);
}

function wireShiftFilters() {
  const searchEl = document.getElementById('shifts-search');
  if (searchEl) {
    searchEl.value = '';
    searchEl.oninput = () => {
      _searchQ = searchEl.value.trim();
      renderFilteredShifts();
    };
  }
  const statusEl = document.getElementById('shifts-status-filter');
  if (statusEl) {
    statusEl.value = 'all';
    statusEl.onchange = () => {
      _statusFilter = statusEl.value;
      renderFilteredShifts();
    };
  }
  window._shiftsClearFilters = () => {
    _searchQ = '';
    _statusFilter = 'all';
    if (searchEl) searchEl.value = '';
    if (statusEl) statusEl.value = 'all';
    renderFilteredShifts();
  };
}

function getShiftStatusKey(s) {
  const now     = new Date();
  const startDt = parseUKDate(s.start);
  const endDt   = parseUKDate(s.end);
  if (s.status === 'cancelled' || s.status === 'Cancelled') return 'cancelled';
  if (startDt && endDt && startDt <= now && now <= endDt) return 'ongoing';
  if (endDt && endDt < now) return 'completed';
  return 'upcoming';
}

function matchesShiftFilters(s) {
  if (_statusFilter !== 'all' && getShiftStatusKey(s) !== _statusFilter) return false;
  if (_searchQ) {
    const q = _searchQ.toLowerCase();
    const match = (s.place_name || '').toLowerCase().includes(q)
      || (s.company || '').toLowerCase().includes(q)
      || (s.postcode || '').toLowerCase().includes(q);
    if (!match) return false;
  }
  return true;
}

function renderFilteredShifts() {
  const grid   = document.getElementById('shifts-tile-grid');
  const infoEl = document.getElementById('shifts-pg-info');
  if (!grid) return;

  const filtered   = _allResults.filter(matchesShiftFilters);
  const hasFilters = !!_searchQ || _statusFilter !== 'all';

  if (infoEl) {
    infoEl.textContent = _totalShifts
      ? `${_totalShifts} shift${_totalShifts === 1 ? '' : 's'} on this day${hasFilters ? ` · ${filtered.length} matching` : ''}`
      : 'No shifts on this day';
  }

  if (!filtered.length) {
    grid.innerHTML = `
      <div class="tile-empty">
        <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"
             stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px;opacity:.5">
          <rect x="3" y="4" width="18" height="18" rx="2"/>
          <path d="M8 2v4M16 2v4M3 10h18"/>
        </svg>
        <div>${hasFilters ? 'No shifts match these filters' : 'No shifts scheduled for this day'}</div>
        ${hasFilters ? `<button class="btn btn-sm" style="margin-top:12px" onclick="window._shiftsClearFilters()">Clear filters</button>` : ''}
      </div>`;
    return;
  }

  grid.innerHTML = filtered.map(shiftTileHTML).join('');
}

/* ── Date helpers ─────────────────────────────────────────────── */
function toDateStr(d) {
  const y  = d.getFullYear();
  const m  = String(d.getMonth() + 1).padStart(2, '0');
  const dy = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${dy}`;
}

function fmtTime(dt) {
  if (!dt) return '—';
  return dt.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', hour12: false });
}

function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

/* ── Month/day selector ──────────────────────────────────────── */
function renderDateSelector() {
  const container = document.getElementById('shift-date-selector');
  if (!container) return;

  renderMonthDaySelector(container, _activeDate, date => {
    _activeDate = date;
    renderDateSelector();
    fetchAndRenderShifts(date);
  }, 'shift-date');
}

/* ── Public: refresh the currently visible date ───────────────── */
export function refreshCurrentShifts() {
  if (_activeDate) fetchAndRenderShifts(_activeDate);
}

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
  const spinner = document.getElementById('shifts-load-more-spinner');
  if (spinner) spinner.style.display = '';
  try {
    _currentPage++;
    const data    = await fetchShiftsByDate(_activeDate, _currentPage, PAGE_SIZE);
    const results = Array.isArray(data) ? data : (data?.results ?? data?.items ?? []);
    _hasNextPage  = !!(data?.next);
    _allResults   = _allResults.concat(results);
    renderFilteredShifts();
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

  const grid   = document.getElementById('shifts-tile-grid');
  const infoEl = document.getElementById('shifts-pg-info');
  if (!grid) { _loading = false; return; }

  grid.innerHTML = Array(6).fill(`
    <div class="sk-card" style="margin-bottom:0;padding:16px 18px">
      <div class="sk sk-title" style="width:65%;margin-bottom:10px"></div>
      <div class="sk sk-text" style="width:45%;margin-bottom:14px"></div>
      <div class="sk sk-text" style="width:80%;margin-bottom:8px"></div>
      <div class="sk sk-text-sm" style="width:55%"></div>
    </div>`).join('');

  try {
    const data    = await fetchShiftsByDate(dateStr, 1, PAGE_SIZE);
    const rawResults = Array.isArray(data) ? data : (data?.results ?? data?.items ?? []);
    const results = rawResults.filter(s => !/^cancell?ed$/i.test(String(s?.status || '').trim()));
    _hasNextPage  = !!(data?.next);
    _totalShifts  = data?.total ?? results.length;
    _allResults   = results;

    renderFilteredShifts();
    if (_hasNextPage) _setupInfiniteScroll();
  } catch (e) {
    grid.innerHTML = `<div class="tile-error">Failed to load shifts — ${escHtml(e.message)}</div>`;
    if (infoEl) infoEl.textContent = '';
  } finally {
    _loading = false;
  }
}

/* ── Tile HTML ────────────────────────────────────────────────── */
function shiftTileHTML(s) {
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
    ? ''
    : `<button class="btn btn-sm btn-primary"
         onclick="event.stopPropagation();window.openAssignModal(${s.id},${JSON.stringify(s.place_name||'').replace(/"/g,'&quot;')})"
       >Assign</button>`;

  const editBtn = (isPast || isCancelled)
    ? ''
    : `<button class="btn btn-sm" onclick="event.stopPropagation();window.openEditShiftModal(${s.id})">Edit</button>`;

  return `
    <div class="record-tile" onclick="event.target.closest('button') || window.openShiftDetail(${s.id})" role="button" tabindex="0">
      <div class="record-tile-head">
        <div style="min-width:0;flex:1">
          <div class="record-tile-title">${escHtml(s.place_name)}</div>
          <div class="record-tile-sub">${escHtml(s.company || s.postcode || 'Shift')}</div>
        </div>
        ${statusPill}
      </div>
      <div class="record-tile-meta">
        <div class="record-tile-row">
          <span class="record-tile-label">Time</span>
          <span class="record-tile-val">${timeStr}</span>
        </div>
        <div class="record-tile-row">
          <span class="record-tile-label">Date</span>
          <span class="record-tile-val">${dateStr}</span>
        </div>
        ${s.postcode ? `
        <div class="record-tile-row">
          <span class="record-tile-label">Postcode</span>
          <span class="record-tile-val">${escHtml(s.postcode)}</span>
        </div>` : ''}
      </div>
      <div class="record-tile-footer">
        <div class="record-tile-actions">${assignBtn}${editBtn}</div>
        <span class="record-tile-hint">Details →</span>
      </div>
    </div>`;
}
