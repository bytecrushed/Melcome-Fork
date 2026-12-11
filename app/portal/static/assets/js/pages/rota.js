import { openModal, closeModal, parseUKDate } from '../utils.js';
import { createCompanyNormaliser } from '../normalise.js';
import { showConfirm } from '../ui.js';
import { fetchLocations } from '../api/locations-api.js';
import { fetchAllStaff, fetchUserById } from '../api/staff-api.js';
import { normaliseFullProfile } from '../staff/staff-detail.js';
import {
  fetchRotasByMonth, createRota, fetchRotaDetail, deleteRota, createRotaShift, deleteRotaShift,
  assignStaffToRotaShift, unassignStaffFromRotaShift, publishRota,
  createRotaShiftPublished, cancelRotaShiftPublished, editRotaShiftPublished,
  assignStaffToRotaShiftPublished, cancelStaffFromRotaShiftPublished,
} from '../api/rota-api.js';

/* ══════════════════════════════════════════════════════════════════
   ROTA PAGE — Full-width 7-day column view divided by sub-company
   No sidebar, no Staff View tab, no job color coding or legend key.
   Every mutation POSTs/PATCHes/DELETEs to the server and re-fetches.
   ══════════════════════════════════════════════════════════════════ */

// ── CONSTANTS ─────────────────────────────────────────────────────
const DAYS           = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const MONTHS         = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const MONTHS_FUL     = ['January', 'February', 'March', 'April', 'May', 'June',
                        'July', 'August', 'September', 'October', 'November', 'December'];
const _WEEKDAY_SHORT = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

const SHIFT_DESC_KEY = 'melcombe_rota_shift_descriptions';
const MONTH_BEFORE   = 12;
const MONTH_AFTER    = 12;

// ── STATE ─────────────────────────────────────────────────────────
let _locations         = [];   // [{ id, name, rawCompany, company, address, postcode }]
let _companyNormaliser = createCompanyNormaliser([]);
let _allStaff          = [];   // [{ id, name }]
let _staffLoadPromise  = null;

let _monthOffset       = 0;
let _apiRotas          = [];
let _listReqGen        = 0;
let _builderRequestGen = 0;

let _currentRota       = null; // { id, name, status, weekStart, weekEnd }
let _rota              = {};   // { [locId]: [...shifts] }

let _activeCompany     = 'ALL';
let _activeLocFilter   = 'ALL';
let _rotaSearchQ       = '';
const _collapsedCompanies = new Map();

let _activeCell        = null; // { rotaShiftId, locId }
let _pendingAssignIds  = new Set();

let _detailRotaShiftId = null;
let _detailLocId       = null;
let _detailPendingIds  = new Set();

const _locallyRemovedStaff = new Map();

function _markStaffLocallyRemoved(rotaShiftId, userId) {
  if (!_locallyRemovedStaff.has(rotaShiftId)) _locallyRemovedStaff.set(rotaShiftId, new Set());
  _locallyRemovedStaff.get(rotaShiftId).add(userId);
}

function _clearStaffLocallyRemoved(rotaShiftId, userId) {
  _locallyRemovedStaff.get(rotaShiftId)?.delete(userId);
}

// ── ESCAPE & FORMAT HELPERS ───────────────────────────────────────
function _escapeHtml(str) {
  if (str == null) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function _escapeJsStr(str) {
  if (str == null) return '';
  return String(str).replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/"/g, '\\"');
}

function _companyLabel(company) {
  const c = (company || '').trim();
  return c || 'Other';
}

function _initials(name) {
  return (name || '?').split(' ').slice(0, 2).map(w => w[0] || '').join('').toUpperCase();
}

function _calcHours(s, e) {
  if (!s || !e) return 0;
  const [sh, sm] = s.split(':').map(Number);
  const [eh, em] = e.split(':').map(Number);
  let diff = (eh * 60 + em) - (sh * 60 + sm);
  if (diff < 0) diff += 24 * 60;
  return diff / 60;
}

function _mondayOf(d) {
  const m = new Date(d);
  const dow = m.getDay();
  m.setDate(m.getDate() - (dow === 0 ? 6 : dow - 1));
  m.setHours(0, 0, 0, 0);
  return m;
}

function _isoDate(d) {
  const p = n => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

function _addDaysIso(dateStr, days) {
  const d = new Date(dateStr + 'T00:00:00');
  d.setDate(d.getDate() + days);
  return _isoDate(d);
}

function _isMonday(dateStr) {
  return new Date(dateStr + 'T00:00:00').getDay() === 1;
}

function _weekOfMonth(d) {
  let count = 0;
  const cur = new Date(d.getFullYear(), d.getMonth(), 1);
  while (cur <= d) {
    if (cur.getDay() === 1) count++;
    cur.setDate(cur.getDate() + 1);
  }
  return count;
}

function _monthOffsetForDate(d) {
  const today = new Date();
  return (d.getFullYear() - today.getFullYear()) * 12 + (d.getMonth() - today.getMonth());
}

function _monthYearForOffset(offset) {
  const d = new Date(new Date().getFullYear(), new Date().getMonth() + offset, 1);
  return { month: d.getMonth() + 1, year: d.getFullYear() };
}

function _getWeekDates() {
  const mon = _currentRota
    ? new Date(_currentRota.weekStart + 'T00:00:00')
    : _mondayOf(new Date());
  return DAYS.map((_, i) => {
    const d = new Date(mon);
    d.setDate(mon.getDate() + i);
    return d;
  });
}

function _fmtDate(d) { return d.getDate() + ' ' + MONTHS[d.getMonth()]; }
function _fmtDayDate(d) { return `${_WEEKDAY_SHORT[d.getDay()]} ${_fmtDate(d)}`; }

function _fmtRange(weekStartIso, weekEndIso) {
  const d1 = new Date(weekStartIso + 'T00:00:00');
  const d2 = weekEndIso
    ? new Date(weekEndIso + 'T00:00:00')
    : (() => { const d = new Date(d1); d.setDate(d1.getDate() + 6); return d; })();
  return `${d1.getDate()} ${MONTHS[d1.getMonth()]} – ${d2.getDate()} ${MONTHS[d2.getMonth()]}`;
}

function _fmt12h(hhmm) {
  if (!hhmm) return '';
  const [h, m] = hhmm.split(':').map(Number);
  const period = h >= 12 ? 'PM' : 'AM';
  const h12    = h % 12 === 0 ? 12 : h % 12;
  return `${h12}:${String(m).padStart(2, '0')} ${period}`;
}

function _getWeekLabel() {
  const dates = _getWeekDates();
  return `w/c ${dates[0].getDate()} ${MONTHS[dates[0].getMonth()]} ${dates[0].getFullYear()}`;
}

function _ordinalShiftName(index) {
  return `Shift ${index + 1}`;
}

function _isoToHHMM(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  if (!d) {
    const m = /T(\d{2}):(\d{2})/.exec(iso);
    return m ? `${m[1]}:${m[2]}` : '';
  }
  const parts = new Intl.DateTimeFormat('en-GB', {
    hour: '2-digit', minute: '2-digit', hour12: false, timeZone: 'Europe/London'
  }).formatToParts(d);
  const hh = parts.find(p => p.type === 'hour')?.value || '00';
  const mm = parts.find(p => p.type === 'minute')?.value || '00';
  return `${hh}:${mm}`;
}

function _isoToDateStr(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  if (!d) {
    const m = /^(\d{4}-\d{2}-\d{2})T/.exec(iso);
    return m ? m[1] : '';
  }
  const parts = new Intl.DateTimeFormat('en-CA', {
    year: 'numeric', month: '2-digit', day: '2-digit', timeZone: 'Europe/London'
  }).formatToParts(d);
  const yyyy = parts.find(p => p.type === 'year')?.value;
  const mm   = parts.find(p => p.type === 'month')?.value;
  const dd   = parts.find(p => p.type === 'day')?.value;
  return `${yyyy}-${mm}-${dd}`;
}

function _staffId(st) {
  if (!st || typeof st !== 'object') return st;
  return st.id ?? st.user_id ?? st.user?.id ?? st.user?.user_id;
}

function _staffName(st) {
  if (!st) return 'Staff';
  if (typeof st !== 'object') return st;
  return st.full_name || st.name || st.user_full_name
    || st.user?.full_name || st.user?.name
    || `Staff ${_staffId(st) ?? ''}`.trim();
}

function _isCancelled(status) {
  return typeof status === 'string' && /^cancell?ed$/i.test(status.trim());
}

function _isStaffCancelled(st) {
  if (!st || typeof st !== 'object') return false;
  return _isCancelled(st.status) || _isCancelled(st.assignment_status) || _isCancelled(st.staff_status);
}

function _isPublished() {
  return _currentRota?.status === 'published';
}

function _statusStyle(status) {
  if (status === 'published') return { cls: 'rota-status-published', label: 'Published' };
  return { cls: 'rota-status-draft', label: 'Draft' };
}

function _loadShiftDescs() {
  try { return JSON.parse(localStorage.getItem(SHIFT_DESC_KEY)) || {}; }
  catch { return {}; }
}

function _rememberShiftDesc(rotaShiftId, desc) {
  if (rotaShiftId == null || !desc) return;
  const map = _loadShiftDescs();
  map[rotaShiftId] = desc;
  localStorage.setItem(SHIFT_DESC_KEY, JSON.stringify(map));
}

// ── DATA LOADERS ──────────────────────────────────────────────────
function _rebuildCompanyNormaliser() {
  _companyNormaliser = createCompanyNormaliser(_locations.map(l => l.rawCompany), 'Other');
  _locations.forEach(l => {
    l.company = _companyNormaliser.resolve(l.rawCompany);
  });
}

async function _loadLocations() {
  const raw = await fetchLocations();
  _locations = raw.map(l => ({
    id:         l.id,
    name:       l.place_name || `Location ${l.id}`,
    rawCompany: (l.company || '').trim(),
    company:    'Other',
    address:    l.address || '',
    postcode:   l.postcode || '',
  }));
  _rebuildCompanyNormaliser();
}

function _loadStaff() {
  _staffLoadPromise = (async () => {
    try {
      const raw = await fetchAllStaff();
      _allStaff = raw
        .map(s => ({ id: s.id, name: s.full_name?.trim() || `Staff ${s.id}` }))
        .sort((a, b) => a.name.localeCompare(b.name));
    } catch (e) {
      _staffLoadPromise = null;
      throw e;
    }
  })();
  return _staffLoadPromise;
}

// ── SUB-COMPANY & LOCATION HELPERS ────────────────────────────────
function _getCompanies() {
  const set = new Set();
  _locations.forEach(l => set.add(l.company || 'Other'));
  return Array.from(set).sort((a, b) => {
    if (a === 'Other') return 1;
    if (b === 'Other') return -1;
    return a.localeCompare(b);
  });
}

function _locationsForCompany(company) {
  const list = company && company !== 'ALL'
    ? _locations.filter(l => (l.company || 'Other') === company)
    : [..._locations];
  return list.sort((a, b) => a.name.localeCompare(b.name));
}

function _shiftsForCompany(company) {
  const locs = company && company !== 'ALL'
    ? _locations.filter(l => (l.company || 'Other') === company)
    : _locations;
  const out = [];
  locs.forEach(loc => {
    (_rota[loc.id] || []).forEach(s => out.push({ shift: s, loc }));
  });
  return out;
}

function _matchesToolbarFilters(shift, loc) {
  if (_activeCompany !== 'ALL' && (loc.company || 'Other') !== _activeCompany) return false;
  if (_activeLocFilter !== 'ALL' && String(loc.id) !== String(_activeLocFilter)) return false;
  if (_rotaSearchQ) {
    const q = _rotaSearchQ.toLowerCase();
    const inVenue = (loc.name || '').toLowerCase().includes(q)
      || (loc.company || '').toLowerCase().includes(q)
      || (loc.rawCompany || '').toLowerCase().includes(q)
      || (loc.postcode || '').toLowerCase().includes(q);
    const inStaff = (shift.staff || []).some(st => _staffName(st).toLowerCase().includes(q));
    if (!inVenue && !inStaff) return false;
  }
  return true;
}

function _staffShifts(userId) {
  let shifts = 0, hours = 0;
  _locations.forEach(loc => (_rota[loc.id] || []).forEach(s => {
    if ((s.staff || []).some(st => _staffId(st) === userId)) {
      shifts++;
      hours += _calcHours(s.start, s.end);
    }
  }));
  return { shifts, hours };
}

function _getVisibleTotals() {
  const staffSet = new Set();
  let totalShifts = 0, totalHours = 0;
  _locations.forEach(loc => {
    (_rota[loc.id] || []).forEach(s => {
      if (!_matchesToolbarFilters(s, loc)) return;
      totalShifts++;
      totalHours += _calcHours(s.start, s.end);
      (s.staff || []).forEach(st => staffSet.add(_staffId(st)));
    });
  });
  return { staff: staffSet.size, shifts: totalShifts, hours: Math.round(totalHours) };
}

function _detailToGrid(detail) {
  const grid = {};
  _locations.forEach(loc => { grid[loc.id] = []; });
  const descCache = _loadShiftDescs();
  let addedOrUpdatedLoc = false;

  (detail.locations || []).forEach(entry => {
    const loc = entry.location;
    if (!loc?.id) return;
    if (!grid[loc.id]) grid[loc.id] = [];

    const existing = _locations.find(l => l.id === loc.id);
    if (!existing) {
      _locations.push({
        id:         loc.id,
        name:       loc.place_name || `Location ${loc.id}`,
        rawCompany: (loc.company || '').trim(),
        company:    'Other',
        address:    loc.address || '',
        postcode:   loc.postcode || '',
      });
      addedOrUpdatedLoc = true;
    } else if (!existing.rawCompany && loc.company) {
      existing.rawCompany = (loc.company || '').trim();
      addedOrUpdatedLoc = true;
    }

    const removedIds = _locallyRemovedStaff.get(entry.rota_shift_id);
    const rawStaff = Array.isArray(entry.staff) ? entry.staff : [];
    grid[loc.id].push({
      rotaShiftId:      entry.rota_shift_id,
      publishedShiftId: entry.published_shift_id,
      shiftStatus:      entry.status,
      staff:            removedIds ? rawStaff.filter(st => !removedIds.has(_staffId(st))) : rawStaff,
      startIso:         entry.start,
      endIso:           entry.end,
      start:            _isoToHHMM(entry.start),
      end:              _isoToHHMM(entry.end),
      description:      entry.description || descCache[entry.rota_shift_id] || null,
    });
  });

  if (addedOrUpdatedLoc) _rebuildCompanyNormaliser();
  return grid;
}

// ── ENTRY POINT ──────────────────────────────────────────────────
export async function renderRotaPage() {
  _monthOffset     = _monthOffsetForDate(_mondayOf(new Date()));
  _activeCell      = null;
  _currentRota     = null;
  _rota            = {};
  _apiRotas        = [];
  _activeCompany   = 'ALL';
  _activeLocFilter = 'ALL';
  _rotaSearchQ     = '';

  _builderRequestGen += 1;
  _showBuilder();
  _renderMonthPicker();
  _resetBuilderToCurrentWeek();

  try {
    await _loadLocations();
  } catch (e) {
    console.error('Failed to load locations', e);
  }

  _renderCompanyTabs();
  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();

  _loadStaff().catch(e => console.error('Failed to load staff list', e));

  const rotas = await _loadAndRenderMonth();
  const currentWeekStart = _isoDate(_mondayOf(new Date()));
  const target = rotas.find(r => r.week_start === currentWeekStart) || rotas[0];
  if (target) await window.rotaOpenBuilder(target.id);
}

function _showBuilder() {
  const builderEl = document.getElementById('rota-builder-view');
  const contentEl = document.getElementById('content');
  if (!builderEl) return;
  builderEl.style.display = 'flex';
  if (contentEl) {
    contentEl.style.padding  = '0';
    contentEl.style.overflow = 'hidden';
    contentEl.style.position = 'relative';
  }
}

function _resetBuilderToCurrentWeek() {
  _builderRequestGen += 1;
  window.rbClosePanel();
  _currentRota = null;
  _rota        = {};
  _activeCell  = null;

  const titleEl = document.getElementById('rb-title-text');
  if (titleEl) titleEl.textContent = 'Weekly Rota';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) badgeEl.style.display = 'none';

  _renderCompanyTabs();
  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();
  _applyReadOnlyState();
  _renderRotaPicker();
}

function _applyReadOnlyState() {
  const hasRota = !!_currentRota;
  const pub = _isPublished();

  const pubBtn = document.getElementById('rb-header-publish-btn');
  if (pubBtn) {
    pubBtn.style.display = hasRota ? '' : 'none';
    pubBtn.disabled      = pub;
    pubBtn.style.opacity = pub ? '0.5' : '';
    pubBtn.style.cursor  = pub ? 'not-allowed' : '';
    pubBtn.innerHTML = pub
      ? `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><polyline points="20 6 9 17 4 12"/></svg>Published`
      : `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>Publish`;
  }

  const exportBtn = document.getElementById('rb-header-export-btn');
  if (exportBtn) exportBtn.style.display = pub ? '' : 'none';

  const addShiftBtn = document.getElementById('rb-header-add-shift-btn');
  if (addShiftBtn) addShiftBtn.style.display = hasRota ? '' : 'none';

  const deleteBtn = document.getElementById('rb-header-delete-btn');
  if (deleteBtn) deleteBtn.style.display = hasRota && !pub ? '' : 'none';
}

// ── MONTH & ROTA PICKERS (IN HEADER) ──────────────────────────────
function _renderMonthPicker() {
  const monthPicker = document.getElementById('rota-month-picker');
  if (!monthPicker) return;
  const today = new Date();
  const options = [];
  const firstOffset = Math.min(-MONTH_BEFORE, _monthOffset);
  const lastOffset  = Math.max(MONTH_AFTER, _monthOffset);
  for (let i = firstOffset; i <= lastOffset; i++) {
    const date = new Date(today.getFullYear(), today.getMonth() + i, 1);
    options.push(`<option value="${i}">${MONTHS_FUL[date.getMonth()]} ${date.getFullYear()}</option>`);
  }
  monthPicker.innerHTML = options.join('');
  monthPicker.value = String(_monthOffset);
  monthPicker.onchange = () => window.rotaSetMonth(Number(monthPicker.value), true);
}

window.rotaSetMonth = async function(offset, autoOpenFirst = false) {
  _monthOffset = offset;
  _renderMonthPicker();
  const rotas = await _loadAndRenderMonth();
  if (autoOpenFirst) {
    if (rotas.length) {
      const currentWeekStart = _isoDate(_mondayOf(new Date()));
      const pick = rotas.find(r => r.week_start === currentWeekStart) || rotas[0];
      await window.rotaOpenBuilder(pick.id);
    } else {
      _resetBuilderToCurrentWeek();
    }
  }
  return rotas;
};

async function _loadAndRenderMonth() {
  const gen = ++_listReqGen;
  const picker = document.getElementById('rota-picker');
  if (picker) {
    picker.innerHTML = `<option value="">Loading rotas…</option>`;
    picker.disabled = true;
  }

  const { month, year } = _monthYearForOffset(_monthOffset);
  let rotas;
  try {
    rotas = await fetchRotasByMonth(month, year);
  } catch (e) {
    if (gen !== _listReqGen) return [];
    if (picker) {
      picker.innerHTML = `<option value="">Failed to load rotas</option>`;
      picker.disabled = true;
    }
    return [];
  }
  if (gen !== _listReqGen) return [];

  _apiRotas = (Array.isArray(rotas) ? rotas : []).sort((a, b) => a.week_start.localeCompare(b.week_start));
  _renderRotaPicker();
  return _apiRotas;
}

function _renderRotaPicker() {
  const picker = document.getElementById('rota-picker');
  if (!picker) return;

  if (!_apiRotas.length) {
    const d = new Date(new Date().getFullYear(), new Date().getMonth() + _monthOffset, 1);
    picker.innerHTML = `<option value="">No rotas in ${MONTHS[d.getMonth()]} ${d.getFullYear()}</option>`;
    picker.disabled = true;
    return;
  }

  picker.disabled = false;
  picker.innerHTML = _apiRotas.map(r => {
    const tag = r.status === 'published' ? 'Published' : 'Draft';
    return `<option value="${r.id}">${_escapeHtml(r.name)} (${_fmtRange(r.week_start, r.week_end)}) · ${tag}</option>`;
  }).join('');

  if (_currentRota && _apiRotas.some(r => String(r.id) === String(_currentRota.id))) {
    picker.value = String(_currentRota.id);
  }
  picker.onchange = () => {
    if (picker.value) window.rotaOpenBuilder(picker.value);
  };
}

// ── TOOLBAR FILTERS & COLLAPSIBLE DROPDOWNS ───────────────────────
function _renderCompanyTabs() {
  /* Company filter tabs removed — all sub-companies render directly as collapsible dropdowns. */
}

function _renderLocationFilter() {
  const sel = document.getElementById('rb-location-filter');
  if (!sel) return;

  const locs = _locationsForCompany('ALL');
  const stillValid = _activeLocFilter === 'ALL' || locs.some(l => String(l.id) === String(_activeLocFilter));
  if (!stillValid) _activeLocFilter = 'ALL';

  const byComp = new Map();
  locs.forEach(l => {
    const c = l.company || 'Other';
    if (!byComp.has(c)) byComp.set(c, []);
    byComp.get(c).push(l);
  });
  let html = `<option value="ALL">All locations</option>`;
  for (const [comp, list] of byComp) {
    html += `<optgroup label="${_escapeHtml(comp)}">` +
      list.map(l => `<option value="${l.id}">${_escapeHtml(l.name)}</option>`).join('') +
      `</optgroup>`;
  }
  sel.innerHTML = html;
  sel.value = String(_activeLocFilter);
}

window.rbToggleCompanySection = function(company, currentlyCollapsed) {
  if (!company) return;
  if (currentlyCollapsed) _collapsedCompanies.set(company, false);
  else                    _collapsedCompanies.set(company, true);
  _renderRotaGrid();
};

window.rbToggleAllCompanies = function(collapse) {
  _getCompanies().forEach(c => _collapsedCompanies.set(c, !!collapse));
  _renderRotaGrid();
};

window.rbSetLocationFilter = function(locId) {
  _activeLocFilter = locId || 'ALL';
  _renderSummary();
  _renderRotaGrid();
};

window.rbOnSearchInput = function(val) {
  _rotaSearchQ = (val || '').trim();
  _renderSummary();
  _renderRotaGrid();
};

window.rbClearFilters = function() {
  _activeCompany   = 'ALL';
  _activeLocFilter = 'ALL';
  _rotaSearchQ     = '';
  const inp = document.getElementById('rb-search-input');
  if (inp) inp.value = '';
  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();
};

// ── SUMMARY PILLS ─────────────────────────────────────────────────
function _renderSummary() {
  const t  = _getVisibleTotals();
  const el = document.getElementById('rb-summary-pills');
  if (!el) return;
  el.innerHTML = `
    <div class="rb-sum-pill">
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
      <strong>${t.staff}</strong> staff
    </div>
    <div class="rb-sum-pill">
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
      <strong>${t.shifts}</strong> shifts
    </div>
    <div class="rb-sum-pill">
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>
      <strong>${t.hours}h</strong> total
    </div>`;
}

// ── 7-DAY COLUMN ROTA GRID (COLLAPSIBLE SUB-COMPANY DROPDOWNS) ────
function _renderRotaGrid() {
  const wl = document.getElementById('rb-week-label');
  if (wl) wl.textContent = _getWeekLabel();

  const grid = document.getElementById('rb-rota-grid');
  if (!grid) return;

  if (!_currentRota) {
    grid.innerHTML = `<div class="rb-empty-note">Select a rota above or click <strong>Create rota</strong> to start planning this week.</div>`;
    return;
  }

  const weekDates = _getWeekDates();
  const weekIsos  = weekDates.map(_isoDate);
  const todayIso  = _isoDate(new Date());

  const allCompanies  = _getCompanies();
  const hasAnyFilters = _activeLocFilter !== 'ALL' || !!_rotaSearchQ;

  // Group matching shifts by company -> dayIso -> array of { shift, loc }
  const companyMap = new Map();
  const ensureComp = c => {
    if (!companyMap.has(c)) {
      const byDay = {};
      weekIsos.forEach(iso => { byDay[iso] = []; });
      companyMap.set(c, { byDay, extra: [], totalShifts: 0, totalHours: 0, venueIds: new Set() });
    }
    return companyMap.get(c);
  };

  _locations.forEach(loc => {
    const comp = loc.company || 'Other';
    (_rota[loc.id] || []).forEach(s => {
      if (!_matchesToolbarFilters(s, loc)) return;
      const bucket = ensureComp(comp);
      const dayIso = _isoToDateStr(s.startIso);
      if (bucket.byDay[dayIso]) bucket.byDay[dayIso].push({ shift: s, loc });
      else bucket.extra.push({ shift: s, loc });
      bucket.totalShifts++;
      bucket.totalHours += _calcHours(s.start, s.end);
      bucket.venueIds.add(loc.id);
    });
  });

  // When no search/location filter is active, show ALL canonical sub-companies as dropdowns
  // (companies with shifts this week first & expanded; 0-shift companies below & collapsed).
  // When a filter is active, show matching companies (expanded).
  let companiesToShow = [];
  if (hasAnyFilters) {
    const q = _rotaSearchQ.toLowerCase();
    companiesToShow = allCompanies.filter(c => {
      if (companyMap.has(c) && companyMap.get(c).totalShifts > 0) return true;
      if (_activeLocFilter !== 'ALL') {
        const picked = _locations.find(l => String(l.id) === String(_activeLocFilter));
        return picked && (picked.company || 'Other') === c;
      }
      return q && c.toLowerCase().includes(q);
    });
    companiesToShow.forEach(ensureComp);
  } else {
    allCompanies.forEach(ensureComp);
    companiesToShow = [...allCompanies].sort((a, b) => {
      const sa = companyMap.get(a).totalShifts;
      const sb = companyMap.get(b).totalShifts;
      if ((sa > 0) !== (sb > 0)) return sb > 0 ? 1 : -1;
      if (a === 'Other') return 1;
      if (b === 'Other') return -1;
      return a.localeCompare(b);
    });
  }

  if (!companiesToShow.length) {
    grid.innerHTML = `
      <div class="rb-empty-note">
        ${hasAnyFilters
          ? `No shifts match your current filters. <button class="rb-btn rb-btn-sm" style="margin-left:8px" onclick="window.rbClearFilters()">Clear filters</button>`
          : 'No shifts on this rota yet. Click <strong>Add shift</strong> to get started.'}
      </div>`;
    return;
  }

  const isCompanyCollapsed = company => {
    if (_collapsedCompanies.has(company)) return _collapsedCompanies.get(company);
    if (hasAnyFilters) return false;
    return companyMap.get(company).totalShifts === 0;
  };

  const allCollapsed = companiesToShow.every(isCompanyCollapsed);
  const controlsHtml = companiesToShow.length > 1
    ? `<div class="rb-grid-controls">
        <button type="button" class="rb-btn rb-btn-ghost rb-btn-sm" onclick="window.rbToggleAllCompanies(${!allCollapsed})">
          ${allCollapsed ? 'Expand all companies' : 'Collapse all companies'}
        </button>
      </div>`
    : '';

  const sectionsHtml = companiesToShow.map(company => {
    const data = companyMap.get(company);
    const companyLocCount = _locationsForCompany(company).length;
    const compJs = _escapeJsStr(company);
    const isCollapsed = isCompanyCollapsed(company);

    const dayColumnsHtml = isCollapsed ? '' : weekDates.map((d, i) => {
      const dayIso = weekIsos[i];
      const dayItems = [...(data.byDay[dayIso] || [])].sort((a, b) =>
        a.shift.startIso.localeCompare(b.shift.startIso) || a.loc.name.localeCompare(b.loc.name)
      );
      const isToday = dayIso === todayIso;

      const cardsHtml = dayItems.map(({ shift: s, loc }) => {
        const cancelled = _isCancelled(s.shiftStatus);
        const startDay  = _isoToDateStr(s.startIso);
        const endDay    = _isoToDateStr(s.endIso);
        const overnight = endDay && startDay && endDay !== startDay;

        const staffRows = (s.staff || []).length
          ? (s.staff || []).map(st => {
              const stId = _staffId(st);
              const staffCancelled = cancelled || _isStaffCancelled(st);
              const removeBtn = staffCancelled ? '' : `
                <button class="rb-shift-staff-remove" title="Remove from shift" onclick="event.stopPropagation(); window.rbRemoveStaff(${stId}, ${s.rotaShiftId})">
                  <svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
                </button>`;
              return `<div class="rb-shift-staff-name${staffCancelled ? ' rb-shift-staff-cancelled' : ''}">
                <span>${_escapeHtml(_staffName(st))}</span>${removeBtn}
              </div>`;
            }).join('')
          : `<div class="rb-shift-unassigned">Unassigned</div>`;

        const delBtn = cancelled ? '' : `
          <button class="rb-shift-col-del" title="${_isPublished() ? 'Cancel shift' : 'Remove shift'}" onclick="event.stopPropagation(); window.rbDeleteShift(${s.rotaShiftId})">
            <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>`;

        const assignBtn = cancelled
          ? `<button class="rb-assign-btn-v rb-assign-btn-disabled" disabled title="This shift is cancelled">Assign</button>`
          : `<button class="rb-assign-btn-v" onclick="event.stopPropagation(); window.rbOpenAssignPanel(${s.rotaShiftId}, '${loc.id}')">
              <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
              Assign
            </button>`;

        return `
          <div class="rb-shift-card${cancelled ? ' rb-shift-card-cancelled' : ''}" onclick="window.rbOpenShiftDetail(${s.rotaShiftId}, '${loc.id}')" title="View shift details">
            <div class="rb-shift-card-top">
              <div class="rb-shift-venue">${_escapeHtml(loc.name)}</div>
              ${delBtn}
            </div>
            <div class="rb-shift-time-pop">
              ${_fmt12h(s.start)}<span class="rb-shift-time-sep">→</span>${_fmt12h(s.end)}${overnight ? `<span class="rb-overnight-tag">+1d</span>` : ''}
            </div>
            ${cancelled ? `<span class="rb-cancelled-badge">Cancelled</span>` : ''}
            <div class="rb-shift-staff-list">${staffRows}</div>
            ${assignBtn}
          </div>`;
      }).join('');

      return `
        <div class="rb-day-col${isToday ? ' rb-day-today' : ''}${dayItems.length ? ' rb-day-has-shift' : ''}">
          <div class="rb-day-col-head">
            <div class="rb-day-col-title">
              <span class="rb-day-col-dow">${_WEEKDAY_SHORT[d.getDay()]}</span>
              <span class="rb-day-col-date">${_fmtDate(d)}</span>
            </div>
            <span class="rb-day-col-count">${dayItems.length}</span>
          </div>
          <div class="rb-day-col-body">
            ${cardsHtml || `<div class="rb-day-empty">—</div>`}
            <button type="button" class="rb-day-add-btn" onclick="window.rbOpenAddShift(null, '${compJs}', '${dayIso}')">
              <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
              Add
            </button>
          </div>
        </div>`;
    }).join('');

    return `
      <section class="rb-company-section${isCollapsed ? ' rb-company-collapsed' : ''}">
        <div class="rb-company-header" onclick="window.rbToggleCompanySection('${compJs}', ${isCollapsed})" role="button" tabindex="0" aria-expanded="${!isCollapsed}">
          <div class="rb-company-header-left">
            <svg class="rb-company-chevron" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>
            <span class="rb-company-title">${_escapeHtml(company)}</span>
            <div class="rb-company-stats">
              <span class="rb-company-stat-pill">${companyLocCount} location${companyLocCount !== 1 ? 's' : ''}</span>
              <span class="rb-company-stat-pill">${data.totalShifts} shift${data.totalShifts !== 1 ? 's' : ''}</span>
              <span class="rb-company-stat-pill">${Math.round(data.totalHours)}h</span>
            </div>
          </div>
          <button type="button" class="rb-btn rb-btn-sm" onclick="event.stopPropagation(); window.rbOpenAddShift(null, '${compJs}')">
            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
            Add shift
          </button>
        </div>
        ${isCollapsed ? '' : `<div class="rb-week-columns">${dayColumnsHtml}</div>`}
      </section>`;
  }).join('');

  grid.innerHTML = controlsHtml + sectionsHtml;
}

// ── CREATE ROTA MODAL ─────────────────────────────────────────────
window.openCreateRotaModal = function() {
  const t  = document.getElementById('cr-title');
  const d  = document.getElementById('cr-date');
  const d2 = document.getElementById('cr-end-date');
  const e  = document.getElementById('cr-error');
  if (t)  t.value  = '';
  if (d)  d.value  = _currentRota?.weekStart || _isoDate(_mondayOf(new Date()));
  if (d2) d2.value = '';
  if (e) { e.style.display = 'none'; e.textContent = ''; }
  window.rotaFillEndDate();
  openModal('modal-create-rota');
};

window.rotaFillEndDate = function() {
  const d  = document.getElementById('cr-date');
  const d2 = document.getElementById('cr-end-date');
  const e  = document.getElementById('cr-error');
  const showErr = msg => { if (e) { e.textContent = msg; e.style.display = 'block'; } };
  if (!d?.value) return;

  if (!_isMonday(d.value)) {
    if (d2) d2.value = '';
    showErr('Rotas must start on a Monday — please pick a Monday.');
    return;
  }
  if (e) { e.style.display = 'none'; e.textContent = ''; }
  if (d2) d2.value = _addDaysIso(d.value, 6);
};

window.submitCreateRota = async function() {
  const dEl   = document.getElementById('cr-date');
  const tEl   = document.getElementById('cr-title');
  const eEl   = document.getElementById('cr-error');
  const btn   = document.getElementById('cr-submit-btn');
  const showErr = msg => { if (eEl) { eEl.textContent = msg; eEl.style.display = 'block'; } };

  const startVal = dEl?.value;
  if (!startVal) { showErr('Please select a start date.'); return; }
  if (!_isMonday(startVal)) { showErr('Rotas must start on a Monday — please pick a Monday.'); return; }
  const endVal = _addDaysIso(startVal, 6);

  const start = new Date(startVal + 'T00:00:00');
  const name  = tEl?.value.trim() || `Rota for week ${_weekOfMonth(start)} in ${MONTHS_FUL[start.getMonth()]} ${start.getFullYear()}`;

  if (eEl) eEl.style.display = 'none';
  if (btn) { btn.textContent = 'Creating…'; btn.disabled = true; }

  try {
    const rota = await createRota({ name, week_start: startVal, week_end: endVal });
    closeModal('modal-create-rota');
    if (window.showToast) window.showToast(`"${rota.name || name}" created ✓`);
    await window.rotaSetMonth(_monthOffsetForDate(start), false);
    await window.rotaOpenBuilder(rota.id);
  } catch (e) {
    showErr(e.message || 'Failed to create rota. Please try again.');
  } finally {
    if (btn) { btn.textContent = 'Create rota'; btn.disabled = false; }
  }
};

// ── DELETE DRAFT ROTA ─────────────────────────────────────────────
window.rbDeleteOpenRota = function() {
  if (!_currentRota || _isPublished()) return;
  const { id, name } = _currentRota;
  showConfirm({
    title: 'Delete this rota?',
    message: `"${name}" and every shift/assignment in it will be permanently deleted. This can't be undone.`,
    confirmLabel: 'Delete rota',
    variant: 'danger',
    onConfirm: async () => {
      try {
        await deleteRota(id);
        if (window.showToast) window.showToast('Rota deleted');
        _apiRotas = _apiRotas.filter(r => String(r.id) !== String(id));
        _resetBuilderToCurrentWeek();
        const rotas = await _loadAndRenderMonth();
        if (rotas.length) await window.rotaOpenBuilder(rotas[0].id);
      } catch (e) {
        if (window.showToast) window.showToast('Failed to delete rota — ' + (e.message || ''));
      }
    },
  });
};

// ── OPEN BUILDER ──────────────────────────────────────────────────
window.rotaOpenBuilder = async function(rotaId) {
  const requestGen = ++_builderRequestGen;
  window.rbClosePanel();
  _currentRota = null;
  _rota        = {};

  _showBuilder();

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = 'Loading…';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) badgeEl.style.display = 'none';

  const gridEl = document.getElementById('rb-rota-grid');
  if (gridEl) {
    gridEl.innerHTML = `<div class="rb-empty-note">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>Loading rota…
    </div>`;
  }
  const summaryEl = document.getElementById('rb-summary-pills');
  if (summaryEl) summaryEl.innerHTML = '';
  _applyReadOnlyState();

  let detail;
  try {
    detail = await fetchRotaDetail(rotaId);
  } catch (e) {
    if (requestGen !== _builderRequestGen) return;
    if (tEl) tEl.textContent = 'Failed to load rota';
    if (gridEl) gridEl.innerHTML = `<div class="rb-empty-note rb-error-note">Failed to load rota — ${e.message}</div>`;
    return;
  }

  if (requestGen !== _builderRequestGen) return;
  _applyRotaDetail(detail);
};

function _applyRotaDetail(detail) {
  _currentRota = {
    id: detail.id, name: detail.name, status: detail.status,
    weekStart: detail.week_start, weekEnd: detail.week_end,
  };
  _rota = _detailToGrid(detail);

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = detail.name || 'Weekly Rota';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) {
    const { cls, label } = _statusStyle(detail.status);
    badgeEl.textContent = label;
    badgeEl.className = `rota-status-badge ${cls}`;
    badgeEl.style.display = 'inline-block';
  }

  _renderCompanyTabs();
  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();
  _applyReadOnlyState();
  _renderRotaPicker();
}

async function _refreshBuilderKeepPanel() {
  if (!_currentRota) return;
  const keepCell = _activeCell;
  let detail;
  try {
    detail = await fetchRotaDetail(_currentRota.id);
  } catch (e) {
    if (window.showToast) window.showToast('Failed to refresh rota — ' + (e.message || ''));
    return;
  }
  _applyRotaDetail(detail);

  _activeCell = keepCell;
  const panelOpen = document.getElementById('rb-assign-panel')?.classList.contains('rb-panel-open');
  if (_activeCell && panelOpen && _activeShift()) {
    _renderAssigned();
    _renderStaffList(document.getElementById('rb-staff-search')?.value || '');
  } else {
    window.rbClosePanel();
  }
}

// ── ADD SHIFT PANEL (STRICTLY SCOPED TO SELECTED SUB-COMPANY) ─────
function _populateAddShiftLocations(company, preselectedLocId = null, searchQuery = '') {
  const locSel = document.getElementById('rb-shift-loc');
  const hintEl = document.getElementById('rb-shift-loc-hint');
  if (!locSel) return;

  const q = (searchQuery || '').trim().toLowerCase();
  const companyLocs = _locationsForCompany(company);
  const matching = q
    ? companyLocs.filter(l =>
        l.name.toLowerCase().includes(q)
        || (l.address || '').toLowerCase().includes(q)
        || (l.postcode || '').toLowerCase().includes(q))
    : companyLocs;

  if (!matching.length) {
    locSel.innerHTML = `<option value="">No matching locations for ${_escapeHtml(company)}</option>`;
    if (hintEl) hintEl.textContent = companyLocs.length
      ? `${companyLocs.length} location${companyLocs.length !== 1 ? 's' : ''} in ${company} — none match "${searchQuery}"`
      : `No locations found under ${company}.`;
    return;
  }

  locSel.innerHTML = `<option value="">Select a location…</option>` + matching.map(l => {
    const extra = [l.postcode, l.address].filter(Boolean).join(' · ');
    return `<option value="${l.id}">${_escapeHtml(l.name)}${extra ? ` — ${_escapeHtml(extra)}` : ''}</option>`;
  }).join('');

  if (preselectedLocId != null && matching.some(l => String(l.id) === String(preselectedLocId))) {
    locSel.value = String(preselectedLocId);
  } else if (matching.length === 1) {
    locSel.value = String(matching[0].id);
  }

  if (hintEl) {
    hintEl.textContent = `Showing ${matching.length} location${matching.length !== 1 ? 's' : ''} for ${company}`;
  }
}

window.rbOnShiftCompanyChange = function(company) {
  const filterEl = document.getElementById('rb-shift-loc-filter');
  if (filterEl) filterEl.value = '';
  _populateAddShiftLocations(company, null, '');
};

window.rbOnShiftLocFilterInput = function(val) {
  const compSel = document.getElementById('rb-shift-company');
  const company = compSel ? compSel.value : 'ALL';
  _populateAddShiftLocations(company, null, val);
};

window.rbOpenAddShift = function(locId = null, companyName = null, dayIso = null) {
  if (!_currentRota) return;
  window.rbClosePanel();

  const titleEl = document.getElementById('rb-panel-title');
  if (titleEl) titleEl.textContent = 'Add shift';

  const metaEl = document.getElementById('rb-panel-meta');
  if (metaEl) {
    const tags = [];
    if (companyName && companyName !== 'ALL') tags.push(`<span class="rb-meta-tag">${_escapeHtml(companyName)}</span>`);
    if (dayIso) tags.push(`<span class="rb-meta-tag">${_fmtDayDate(new Date(dayIso + 'T00:00:00'))}</span>`);
    metaEl.innerHTML = tags.join('');
  }

  const assignedEl = document.getElementById('rb-panel-assigned');
  if (assignedEl) assignedEl.style.display = 'none';

  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = 'none';

  const minStart = `${_currentRota.weekStart}T00:00`;
  const maxStart = `${_currentRota.weekEnd}T23:59`;
  const minEnd   = minStart;
  const maxEnd   = `${_addDaysIso(_currentRota.weekEnd, 1)}T23:59`;

  const preselectedLoc = locId != null ? _locations.find(l => String(l.id) === String(locId)) : null;
  const companies = _getCompanies();
  const initialCompany = preselectedLoc
    ? _companyLabel(preselectedLoc.company)
    : (companyName && companyName !== 'ALL')
      ? companyName
      : (_activeCompany !== 'ALL' ? _activeCompany : (companies[0] || 'ALL'));

  const defaultStart = dayIso ? `${dayIso}T09:00` : '';
  const defaultEnd   = dayIso ? `${dayIso}T17:00` : '';

  const listEl = document.getElementById('rb-staff-list-scroll');
  if (listEl) {
    listEl.innerHTML = `
      <div style="padding:0 0 1rem">
        <div class="rb-field">
          <label for="rb-shift-company">Sub-company <span style="color:var(--red)">*</span></label>
          <select id="rb-shift-company" onchange="window.rbOnShiftCompanyChange(this.value)">
            ${companies.map(c => `<option value="${_escapeHtml(c)}"${c === initialCompany ? ' selected' : ''}>${_escapeHtml(c)}</option>`).join('')}
          </select>
        </div>
        <div class="rb-field">
          <label for="rb-shift-loc">Location <span style="color:var(--red)">*</span></label>
          <input type="text" id="rb-shift-loc-filter" placeholder="Filter locations in this company…" autocomplete="off" oninput="window.rbOnShiftLocFilterInput(this.value)" style="margin-bottom:6px">
          <select id="rb-shift-loc"></select>
          <div id="rb-shift-loc-hint" class="rb-field-hint"></div>
        </div>
        <div class="rb-field">
          <label for="rb-shift-start">Start date &amp; time <span style="color:var(--red)">*</span></label>
          <input type="datetime-local" id="rb-shift-start" min="${minStart}" max="${maxStart}" value="${defaultStart}">
        </div>
        <div class="rb-field">
          <label for="rb-shift-end">End date &amp; time <span style="color:var(--red)">*</span></label>
          <input type="datetime-local" id="rb-shift-end" min="${minEnd}" max="${maxEnd}" value="${defaultEnd}">
        </div>
        <div class="rb-field">
          <label for="rb-shift-desc">Description <span style="color:var(--red)">*</span></label>
          <textarea id="rb-shift-desc" class="rb-shift-desc-area" rows="5" maxlength="2000"
            placeholder="e.g. Door security — check ID at entrance, radio check every hour…"></textarea>
        </div>
        <div id="rb-shift-error" style="display:none;color:var(--red);font-size:12px;margin-top:4px"></div>
      </div>`;
    _populateAddShiftLocations(initialCompany, preselectedLoc?.id ?? null, '');
  }

  const footerEl = document.getElementById('rb-panel-footer');
  if (footerEl) {
    footerEl.innerHTML = `
      <button class="rb-btn rb-btn-primary" style="flex:1" onclick="window.rbSubmitAddShift()">Add shift</button>
      <button class="rb-btn" onclick="window.rbClosePanel()">Cancel</button>`;
  }

  const panel = document.getElementById('rb-assign-panel');
  if (panel) panel.classList.add('rb-panel-open');
};

window.rbSubmitAddShift = async function() {
  if (!_currentRota) return;
  const locId   = document.getElementById('rb-shift-loc')?.value;
  const startDT = document.getElementById('rb-shift-start')?.value;
  const endDT   = document.getElementById('rb-shift-end')?.value;
  const desc    = document.getElementById('rb-shift-desc')?.value.trim();
  const errEl   = document.getElementById('rb-shift-error');
  const showErr = msg => { if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; } };

  if (!locId)   { showErr('Please select a location.'); return; }
  if (!startDT) { showErr('Please set a start date and time.'); return; }
  if (!endDT)   { showErr('Please set an end date and time.'); return; }
  if (endDT <= startDT) { showErr('End date & time must be after the start.'); return; }
  if (!desc)    { showErr('Please enter a description.'); return; }

  const [startDate] = startDT.split('T');
  const [endDate]   = endDT.split('T');

  if (startDate < _currentRota.weekStart || startDate > _currentRota.weekEnd) {
    showErr(`Start date must fall within this rota's week (${_fmtDayDate(new Date(_currentRota.weekStart + 'T00:00:00'))} – ${_fmtDayDate(new Date(_currentRota.weekEnd + 'T00:00:00'))}).`);
    return;
  }
  if (endDate < _currentRota.weekStart || endDate > _addDaysIso(_currentRota.weekEnd, 1)) {
    showErr(`End date is too far outside this rota's week (${_fmtDayDate(new Date(_currentRota.weekStart + 'T00:00:00'))} – ${_fmtDayDate(new Date(_currentRota.weekEnd + 'T00:00:00'))}).`);
    return;
  }

  const startDateObj = parseUKDate(startDT);
  const endDateObj   = parseUKDate(endDT);
  const startIso = startDateObj ? startDateObj.toISOString() : null;
  const endIso   = endDateObj ? endDateObj.toISOString() : null;

  const btn = document.querySelector('#rb-panel-footer .rb-btn-primary');
  if (errEl) errEl.style.display = 'none';
  if (btn) { btn.textContent = 'Adding…'; btn.disabled = true; }

  try {
    const payload = { location_id: Number(locId), description: desc, start: startIso, end: endIso };
    const created = _isPublished()
      ? await createRotaShiftPublished(_currentRota.id, payload)
      : await createRotaShift(_currentRota.id, payload);
    const newId = created?.rota_shift_id ?? created?.id;
    _rememberShiftDesc(newId, desc);
    window.rbClosePanel();
    if (window.showToast) window.showToast('Shift added ✓');
    await window.rotaOpenBuilder(_currentRota.id);
  } catch (e) {
    showErr(e.message || 'Failed to add shift. Please try again.');
    if (btn) { btn.textContent = 'Add shift'; btn.disabled = false; }
  }
};

// ── DELETE / CANCEL SHIFT ─────────────────────────────────────────
window.rbDeleteShift = function(rotaShiftId) {
  if (!_currentRota) return;
  const published = _isPublished();
  showConfirm({
    title: published ? 'Cancel shift?' : 'Remove shift?',
    message: published
      ? 'This shift will be cancelled — it stays visible on the rota marked as cancelled.'
      : 'This shift will be permanently removed from the rota.',
    confirmLabel: published ? 'Cancel shift' : 'Remove shift',
    variant: 'danger',
    onConfirm: async () => {
      try {
        if (published) await cancelRotaShiftPublished(rotaShiftId);
        else           await deleteRotaShift(rotaShiftId);
        if (window.showToast) window.showToast(published ? 'Shift cancelled' : 'Shift removed');
        await window.rotaOpenBuilder(_currentRota.id);
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${published ? 'cancel' : 'remove'} shift — ` + (e.message || ''));
      }
    },
  });
};

// ── PUBLISH ROTA ──────────────────────────────────────────────────
window.rbPublish = function() {
  if (!_currentRota) return;
  if (_isPublished()) {
    if (window.showToast) window.showToast('This rota is already published.');
    return;
  }
  showConfirm({
    title: 'Publish this rota?',
    message: `"${_currentRota.name}" will be published and become visible to staff. Any further changes you make will go live immediately.`,
    confirmLabel: 'Publish rota',
    variant: 'primary',
    onConfirm: async () => {
      try {
        await publishRota(_currentRota.id);
        if (window.showToast) window.showToast('Rota published ✓');
        await window.rotaOpenBuilder(_currentRota.id);
      } catch (e) {
        if (window.showToast) window.showToast('Failed to publish — ' + (e.message || ''));
      }
    },
  });
};

// ── ASSIGN STAFF SLIDE-IN PANEL ───────────────────────────────────
function _activeShift() {
  if (!_activeCell) return null;
  return (_rota[_activeCell.locId] || []).find(s => s.rotaShiftId === _activeCell.rotaShiftId) || null;
}

window.rbOpenAssignPanel = async function(rotaShiftId, locId) {
  if (!_currentRota) return;
  window.rbClosePanel();

  _activeCell       = { rotaShiftId: Number(rotaShiftId), locId };
  _pendingAssignIds = new Set();
  const shift = _activeShift();
  if (!shift) return;

  const loc = _locations.find(l => String(l.id) === String(locId));

  const titleEl = document.getElementById('rb-panel-title');
  if (titleEl) titleEl.textContent = 'Assign staff';

  const metaEl = document.getElementById('rb-panel-meta');
  if (metaEl) {
    metaEl.innerHTML = `
      ${loc?.company ? `<span class="rb-meta-tag">${_escapeHtml(loc.company)}</span>` : ''}
      <span class="rb-meta-tag">${_escapeHtml(loc ? loc.name : 'Location')}</span>
      <span class="rb-meta-tag">${_fmt12h(shift.start)} → ${_fmt12h(shift.end)}</span>`;
  }

  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = '';

  const footerEl = document.getElementById('rb-panel-footer');
  if (footerEl) {
    footerEl.innerHTML = `
      <button class="rb-btn rb-btn-primary" style="flex:1" id="rb-assign-submit-btn" onclick="window.rbSubmitAssignStaff()" disabled>Assign staff</button>
      <button class="rb-btn" onclick="window.rbClosePanel()">Cancel</button>`;
  }

  const searchEl = document.getElementById('rb-staff-search');
  if (searchEl) searchEl.value = '';

  _renderAssigned();

  const panel = document.getElementById('rb-assign-panel');
  if (panel) panel.classList.add('rb-panel-open');

  if (!_allStaff.length) {
    const listEl = document.getElementById('rb-staff-list-scroll');
    if (listEl) listEl.innerHTML = `<div style="padding:2rem;text-align:center;color:var(--text-3);font-size:13px">Loading staff…</div>`;
    try {
      await (_staffLoadPromise || _loadStaff());
    } catch (e) {
      if (_activeCell?.rotaShiftId === Number(rotaShiftId) && listEl) {
        listEl.innerHTML = `<div style="padding:2rem;text-align:center;color:var(--red);font-size:13px">Failed to load staff — ${e.message}</div>`;
      }
      return;
    }
    if (_activeCell?.rotaShiftId !== Number(rotaShiftId) || _activeCell?.locId !== locId) return;
  }

  _renderStaffList('');
};

window.rbClosePanel = function() {
  const panel = document.getElementById('rb-assign-panel');
  if (panel) panel.classList.remove('rb-panel-open');
  _activeCell       = null;
  _pendingAssignIds = new Set();
  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = '';
};

window.rbFilterStaff = function() {
  if (!_activeCell) return;
  _renderStaffList(document.getElementById('rb-staff-search')?.value || '');
};

function _renderAssigned() {
  const shift = _activeShift();
  const sec   = document.getElementById('rb-panel-assigned');
  if (!sec) return;

  const assigned = shift?.staff || [];
  if (!assigned.length) { sec.style.display = 'none'; return; }
  sec.style.display = 'block';
  sec.innerHTML = `<div class="rb-panel-section-lbl">Assigned (${assigned.length})</div>
    ${assigned.map(st => {
      const id   = _staffId(st);
      const name = _staffName(st);
      return `
      <div class="rb-assigned-row">
        <div class="rb-avatar">${_initials(name)}</div>
        <span class="rb-assigned-name">${_escapeHtml(name)}</span>
        <button class="rb-btn rb-btn-ghost rb-btn-sm" onclick="window.rbRemoveStaff(${id})">Remove</button>
      </div>`;
    }).join('')}`;
}

function _renderStaffList(filter) {
  if (!_activeCell) return;
  const shift       = _activeShift();
  const assignedIds = new Set((shift?.staff || []).map(_staffId));
  const filtered    = _allStaff.filter(s => !assignedIds.has(s.id) && s.name.toLowerCase().includes(filter.toLowerCase()));
  const el          = document.getElementById('rb-staff-list-scroll');
  if (!el) return;

  if (!filtered.length) {
    const msg = _allStaff.length && _allStaff.every(s => assignedIds.has(s.id))
      ? 'Everyone is already assigned to this shift'
      : 'No staff found';
    el.innerHTML = `<div style="padding:2rem;text-align:center;color:var(--text-3);font-size:13px">${msg}</div>`;
    _updateAssignSubmitBtn();
    return;
  }

  el.innerHTML = filtered.map(s => {
    const isSelected = _pendingAssignIds.has(s.id);
    const { shifts, hours } = _staffShifts(s.id);
    return `
      <div class="rb-staff-item${isSelected ? ' rb-is-assigned' : ''}" onclick="window.rbToggleStaff(${s.id})" title="${_escapeHtml(s.name)}">
        <div class="rb-avatar">${_initials(s.name)}</div>
        <div class="rb-staff-info">
          <div class="rb-staff-name">${_escapeHtml(s.name)}</div>
          <div class="rb-staff-sub">${shifts ? `${shifts} shift${shifts > 1 ? 's' : ''} · ${hours.toFixed(0)}h this week` : 'Not yet scheduled'}</div>
        </div>
        ${isSelected ? `<svg class="rb-check" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><polyline points="20 6 9 17 4 12"/></svg>` : ''}
      </div>`;
  }).join('');
  _updateAssignSubmitBtn();
}

function _updateAssignSubmitBtn() {
  const btn = document.getElementById('rb-assign-submit-btn');
  if (!btn) return;
  const n = _pendingAssignIds.size;
  btn.disabled    = n === 0;
  btn.textContent = n ? `Assign ${n} staff` : 'Assign staff';
}

window.rbToggleStaff = function(userId) {
  if (!_activeCell) return;
  if (_pendingAssignIds.has(userId)) _pendingAssignIds.delete(userId);
  else _pendingAssignIds.add(userId);
  _renderStaffList(document.getElementById('rb-staff-search')?.value || '');
};

window.rbSubmitAssignStaff = async function() {
  if (!_activeCell || !_currentRota) return;
  const ids = [..._pendingAssignIds];
  if (!ids.length) return;

  const rotaShiftId = _activeCell.rotaShiftId;
  const assignFn = _isPublished() ? assignStaffToRotaShiftPublished : assignStaffToRotaShift;
  const btn = document.getElementById('rb-assign-submit-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Assigning…'; }

  const results = await Promise.allSettled(ids.map(id => assignFn(rotaShiftId, id)));
  const failedCount = results.filter(r => r.status === 'rejected').length;
  const okCount = ids.length - failedCount;

  results.forEach((res, i) => { if (res.status === 'fulfilled') _clearStaffLocallyRemoved(rotaShiftId, ids[i]); });
  _pendingAssignIds.clear();

  if (window.showToast) {
    if (failedCount === 0)  window.showToast(`${okCount} staff assigned ✓`);
    else if (okCount === 0) window.showToast(`Failed to assign ${failedCount} staff`);
    else                    window.showToast(`${okCount} assigned, ${failedCount} failed`);
  }

  await _refreshBuilderKeepPanel();
};

window.rbRemoveStaff = function(userId, rotaShiftId) {
  if (!_currentRota) return;
  rotaShiftId = rotaShiftId ?? _activeCell?.rotaShiftId;
  if (rotaShiftId == null) return;

  let shift = null;
  for (const shifts of Object.values(_rota)) {
    const found = (shifts || []).find(s => s.rotaShiftId === rotaShiftId);
    if (found) { shift = found; break; }
  }

  const staffEntry  = (shift?.staff || []).find(st => _staffId(st) === userId);
  const staffMember = _allStaff.find(s => s.id === userId);
  const name = staffMember?.name || (staffEntry ? _staffName(staffEntry) : null) || 'this person';
  const published = _isPublished();

  showConfirm({
    title: published ? 'Cancel assignment?' : 'Remove from shift?',
    message: published
      ? `${name}'s assignment to this shift will be cancelled.`
      : `${name} will be unassigned from this shift.`,
    confirmLabel: published ? 'Cancel assignment' : 'Remove',
    variant: 'danger',
    onConfirm: async () => {
      try {
        if (published) await cancelStaffFromRotaShiftPublished(rotaShiftId, userId);
        else           await unassignStaffFromRotaShift(rotaShiftId, userId);
        _markStaffLocallyRemoved(rotaShiftId, userId);
        if (window.showToast) window.showToast(published ? name.split(' ')[0] + '\'s assignment cancelled' : name.split(' ')[0] + ' removed');
        await _refreshBuilderKeepPanel();
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${published ? 'cancel' : 'remove'} — ` + (e.message || ''));
      }
    },
  });
};

// ── SHIFT DETAIL MODAL ────────────────────────────────────────────
function _detailShift() {
  if (_detailRotaShiftId == null) return null;
  return (_rota[_detailLocId] || []).find(s => s.rotaShiftId === _detailRotaShiftId) || null;
}

window.rbOpenShiftDetail = function(rotaShiftId, locId) {
  if (!_currentRota) return;
  rotaShiftId = Number(rotaShiftId);
  const shift = (_rota[locId] || []).find(s => s.rotaShiftId === rotaShiftId);
  if (!shift) return;

  _detailRotaShiftId = rotaShiftId;
  _detailLocId       = locId;
  _detailPendingIds  = new Set();

  const loc = _locations.find(l => String(l.id) === String(locId));
  const shiftsAtLoc = [...(_rota[locId] || [])].sort((a, b) => a.startIso.localeCompare(b.startIso));
  const idx = shiftsAtLoc.findIndex(s => s.rotaShiftId === rotaShiftId);

  const titleEl = document.getElementById('modal-shift-detail-title');
  if (titleEl) {
    titleEl.textContent = idx >= 0 ? _ordinalShiftName(idx) : 'Shift details';
    if (_isCancelled(shift.shiftStatus)) titleEl.innerHTML += ` <span class="rb-cancelled-badge" style="margin-left:6px">Cancelled</span>`;
  }

  const nameEl = document.getElementById('sd-loc-name');
  if (nameEl) {
    const label = loc ? `${loc.company ? loc.company + ' · ' : ''}${loc.name}` : 'Location';
    nameEl.textContent = label;
  }

  const startEl = document.getElementById('sd-start');
  const endEl   = document.getElementById('sd-end');
  if (startEl) startEl.value = `${_isoToDateStr(shift.startIso)}T${shift.start}`;
  if (endEl)   endEl.value   = `${_isoToDateStr(shift.endIso)}T${shift.end}`;

  const descEl = document.getElementById('sd-desc');
  if (descEl) descEl.value = shift.description || '';

  const editable = _isPublished() && !_isCancelled(shift.shiftStatus);

  const timeEditEl = document.getElementById('sd-time-edit');
  const timeViewEl = document.getElementById('sd-time-view');
  if (timeEditEl) timeEditEl.style.display = editable ? '' : 'none';
  if (timeViewEl) {
    timeViewEl.style.display = editable ? 'none' : 'block';
    timeViewEl.textContent = `${_fmt12h(shift.start)} → ${_fmt12h(shift.end)}`;
  }

  const descViewEl = document.getElementById('sd-desc-view');
  if (descEl) descEl.style.display = editable ? '' : 'none';
  if (descViewEl) {
    descViewEl.style.display = editable ? 'none' : 'block';
    descViewEl.textContent = shift.description || '—';
  }

  const saveBtn = document.getElementById('sd-save-btn');
  if (saveBtn) saveBtn.style.display = editable ? '' : 'none';

  const staffManageEl = document.getElementById('sd-staff-manage');
  if (staffManageEl) staffManageEl.style.display = editable ? '' : 'none';

  const errEl = document.getElementById('sd-error');
  if (errEl) { errEl.style.display = 'none'; errEl.textContent = ''; }

  const searchEl = document.getElementById('sd-staff-search');
  if (searchEl) searchEl.value = '';

  _renderDetailAssigned();
  openModal('modal-shift-detail');

  if (!_allStaff.length) {
    const listEl = document.getElementById('sd-staff-list');
    if (listEl) listEl.innerHTML = `<div style="padding:1rem;text-align:center;color:var(--text-3);font-size:13px">Loading staff…</div>`;
    (_staffLoadPromise || _loadStaff())
      .then(() => { if (_detailRotaShiftId === rotaShiftId) _renderDetailStaffList(''); })
      .catch(e => {
        if (_detailRotaShiftId === rotaShiftId && listEl) {
          listEl.innerHTML = `<div style="padding:1rem;text-align:center;color:var(--red);font-size:13px">Failed to load staff — ${e.message}</div>`;
        }
      });
  } else {
    _renderDetailStaffList('');
  }
};

window.rbSaveShiftDetail = async function() {
  if (!_isPublished()) {
    if (window.showToast) window.showToast('This rota is still a draft — publish it first to edit shift details.');
    return;
  }
  if (_detailRotaShiftId == null) return;

  const descEl  = document.getElementById('sd-desc');
  const startEl = document.getElementById('sd-start');
  const endEl   = document.getElementById('sd-end');

  const desc      = descEl?.value.trim() || '';
  const startVal  = startEl?.value;
  const endVal    = endEl?.value;
  const startDate = startVal ? parseUKDate(startVal) : null;
  const endDate   = endVal ? parseUKDate(endVal) : null;
  const startIso  = startDate ? startDate.toISOString() : undefined;
  const endIso    = endDate ? endDate.toISOString() : undefined;

  const btn = document.getElementById('sd-save-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Saving…'; }

  try {
    await editRotaShiftPublished(_detailRotaShiftId, { description: desc, start: startIso, end: endIso });
    _rememberShiftDesc(_detailRotaShiftId, desc);
    if (window.showToast) window.showToast('Shift details saved ✓');
    await _refreshShiftDetailModal();
  } catch (e) {
    if (window.showToast) window.showToast('Failed to save — ' + (e.message || ''));
  } finally {
    if (btn) { btn.disabled = !_isPublished(); btn.textContent = 'Save changes'; }
  }
};

function _renderDetailAssigned() {
  const shift = _detailShift();
  const el = document.getElementById('sd-assigned-list');
  if (!el) return;
  const assigned  = shift?.staff || [];
  const cancelled = _isCancelled(shift?.shiftStatus);
  const canManage = _isPublished() && !cancelled;
  if (!assigned.length) {
    el.innerHTML = `<div style="font-size:12px;color:var(--text-3)">No one assigned yet</div>`;
    return;
  }
  el.innerHTML = assigned.map(st => {
    const id   = _staffId(st);
    const name = _staffName(st);
    const staffCancelled = cancelled || _isStaffCancelled(st);
    const removeBtn = (canManage && !staffCancelled) ? `
      <button class="rb-shift-staff-remove" title="Remove from shift" onclick="window.rbDetailRemoveStaff(${id})">
        <svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
      </button>` : '';
    return `
      <div class="rb-shift-staff-name${staffCancelled ? ' rb-shift-staff-cancelled' : ''}">
        <span>${_escapeHtml(name)}</span>${removeBtn}
      </div>`;
  }).join('');
}

function _renderDetailStaffList(filter) {
  const shift       = _detailShift();
  const assignedIds = new Set((shift?.staff || []).map(_staffId));
  const filtered    = _allStaff.filter(s => !assignedIds.has(s.id) && s.name.toLowerCase().includes(filter.toLowerCase()));
  const el          = document.getElementById('sd-staff-list');
  if (!el || !_isPublished()) return;

  if (!filtered.length) {
    const msg = _allStaff.length && _allStaff.every(s => assignedIds.has(s.id))
      ? 'Everyone is already assigned to this shift'
      : 'No staff found';
    el.innerHTML = `<div style="padding:1rem;text-align:center;color:var(--text-3);font-size:13px">${msg}</div>`;
    _updateDetailAssignBtn();
    return;
  }

  el.innerHTML = filtered.map(s => {
    const isSelected = _detailPendingIds.has(s.id);
    return `
      <div class="rb-staff-item${isSelected ? ' rb-is-assigned' : ''}" onclick="window.rbDetailToggleStaff(${s.id})" title="${_escapeHtml(s.name)}">
        <div class="rb-avatar">${_initials(s.name)}</div>
        <div class="rb-staff-info"><div class="rb-staff-name">${_escapeHtml(s.name)}</div></div>
        ${isSelected ? `<svg class="rb-check" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><polyline points="20 6 9 17 4 12"/></svg>` : ''}
      </div>`;
  }).join('');
  _updateDetailAssignBtn();
}

function _updateDetailAssignBtn() {
  const btn = document.getElementById('sd-assign-btn');
  if (!btn) return;
  if (_isCancelled(_detailShift()?.shiftStatus)) {
    btn.disabled = true;
    btn.textContent = 'Shift cancelled';
    return;
  }
  const n = _detailPendingIds.size;
  btn.disabled = n === 0;
  btn.textContent = n ? `Assign ${n} selected` : 'Assign selected';
}

window.rbDetailFilterStaff = function() {
  _renderDetailStaffList(document.getElementById('sd-staff-search')?.value || '');
};

window.rbDetailToggleStaff = function(userId) {
  if (!_isPublished()) return;
  if (_detailPendingIds.has(userId)) _detailPendingIds.delete(userId);
  else _detailPendingIds.add(userId);
  _renderDetailStaffList(document.getElementById('sd-staff-search')?.value || '');
};

window.rbDetailSubmitAssign = async function() {
  if (!_isPublished() || _detailRotaShiftId == null) return;
  const ids = [..._detailPendingIds];
  if (!ids.length) return;

  const rotaShiftId = _detailRotaShiftId;
  const assignFn = _isPublished() ? assignStaffToRotaShiftPublished : assignStaffToRotaShift;
  const btn = document.getElementById('sd-assign-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Assigning…'; }

  const results = await Promise.allSettled(ids.map(id => assignFn(rotaShiftId, id)));
  const failedCount = results.filter(r => r.status === 'rejected').length;
  const okCount = ids.length - failedCount;

  results.forEach((res, i) => { if (res.status === 'fulfilled') _clearStaffLocallyRemoved(rotaShiftId, ids[i]); });
  _detailPendingIds.clear();

  if (window.showToast) {
    if (failedCount === 0)  window.showToast(`${okCount} staff assigned ✓`);
    else if (okCount === 0) window.showToast(`Failed to assign ${failedCount} staff`);
    else                    window.showToast(`${okCount} assigned, ${failedCount} failed`);
  }

  await _refreshShiftDetailModal();
};

window.rbDetailRemoveStaff = function(userId) {
  if (!_isPublished() || _detailRotaShiftId == null) return;
  const rotaShiftId = _detailRotaShiftId;
  const staffEntry  = (_detailShift()?.staff || []).find(st => _staffId(st) === userId);
  const staffMember = _allStaff.find(s => s.id === userId);
  const name = staffMember?.name || (staffEntry ? _staffName(staffEntry) : null) || 'this person';
  const published = _isPublished();

  showConfirm({
    title: published ? 'Cancel assignment?' : 'Remove from shift?',
    message: published
      ? `${name}'s assignment to this shift will be cancelled.`
      : `${name} will be unassigned from this shift.`,
    confirmLabel: published ? 'Cancel assignment' : 'Remove',
    variant: 'danger',
    onConfirm: async () => {
      try {
        if (published) await cancelStaffFromRotaShiftPublished(rotaShiftId, userId);
        else           await unassignStaffFromRotaShift(rotaShiftId, userId);
        _markStaffLocallyRemoved(rotaShiftId, userId);
        if (window.showToast) window.showToast(published ? name.split(' ')[0] + '\'s assignment cancelled' : name.split(' ')[0] + ' removed');
        await _refreshShiftDetailModal();
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${published ? 'cancel' : 'remove'} — ` + (e.message || ''));
      }
    },
  });
};

async function _refreshShiftDetailModal() {
  if (!_currentRota) return;
  let detail;
  try {
    detail = await fetchRotaDetail(_currentRota.id);
  } catch (e) {
    if (window.showToast) window.showToast('Failed to refresh — ' + (e.message || ''));
    return;
  }
  _applyRotaDetail(detail);
  _renderDetailAssigned();
  _renderDetailStaffList(document.getElementById('sd-staff-search')?.value || '');
}

// ── EXPORT TO EXCEL (UNIFORM STYLING, NO RANDOM JOB COLORS) ───────
const XL_DAY_NAMES      = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
const XL_BLOCK_COLS     = 5;
const XL_HEADER_FILL    = 'FF004F4F';
const XL_SUBHEADER_FILL = 'FFE0F2F2';
const XL_SUBHEADER_TEXT = 'FF004F4F';
const XL_ALT_ROW_FILL   = 'FFF7F7F5';
const XL_THIN_BORDER    = { style: 'thin', color: { argb: 'FFD8D8D8' } };
const XL_DAY_BORDER     = { style: 'medium', color: { argb: 'FF004F4F' } };

function _excelTimeFraction(hhmm) {
  if (!hhmm) return null;
  const [h, m] = hhmm.split(':').map(Number);
  return (h * 60 + m) / (24 * 60);
}

function _collectExportRows() {
  const rows = [];
  const locs = [..._locations].sort((a, b) =>
    _companyLabel(a.company).localeCompare(_companyLabel(b.company)) || a.name.localeCompare(b.name)
  );
  locs.forEach(loc => {
    (_rota[loc.id] || []).forEach(s => {
      if (_isCancelled(s.shiftStatus)) return;
      const dayIdx = new Date(_isoToDateStr(s.startIso) + 'T00:00:00').getDay();
      const mondayIdx = dayIdx === 0 ? 6 : dayIdx - 1;
      (s.staff || []).forEach(st => {
        if (_isStaffCancelled(st)) return;
        rows.push({
          company: _companyLabel(loc.company),
          locName: `${_companyLabel(loc.company)} — ${loc.name}`,
          dayIdx:  mondayIdx,
          userId:  _staffId(st),
          name:    _staffName(st),
          start:   s.start,
          end:     s.end,
          hours:   _calcHours(s.start, s.end),
        });
      });
    });
  });
  return rows;
}

function _buildRotaSheet(wb, rows) {
  const ws = wb.addWorksheet('Rota');
  const byLoc = new Map();
  rows.forEach(r => {
    if (!byLoc.has(r.locName)) byLoc.set(r.locName, { days: Array.from({ length: 7 }, () => []) });
    byLoc.get(r.locName).days[r.dayIdx].push(r);
  });

  ws.getColumn(1).width = 28;
  for (let d = 0; d < 7; d++) {
    const base = 2 + d * XL_BLOCK_COLS;
    ws.getColumn(base).width = 22;
    ws.getColumn(base + 1).width = 9;
    ws.getColumn(base + 2).width = 9;
    ws.getColumn(base + 3).width = 8;
    ws.getColumn(base + 4).width = 2;
  }

  const headerRow = ws.getRow(1);
  headerRow.height = 22;
  XL_DAY_NAMES.forEach((name, d) => {
    const base = 2 + d * XL_BLOCK_COLS;
    ws.mergeCells(1, base, 1, base + 3);
    const cell = ws.getCell(1, base);
    cell.value = name;
    cell.font = { bold: true, size: 12, color: { argb: 'FFFFFFFF' } };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_HEADER_FILL } };
    cell.alignment = { horizontal: 'center', vertical: 'middle' };
    cell.border = { top: XL_DAY_BORDER, bottom: XL_DAY_BORDER, left: XL_DAY_BORDER, right: XL_DAY_BORDER };
  });

  const subRow = ws.getRow(2);
  subRow.height = 18;
  const venueHeaderCell = ws.getCell(2, 1);
  venueHeaderCell.value = 'Company / Venue';
  venueHeaderCell.font = { bold: true, color: { argb: XL_SUBHEADER_TEXT } };
  venueHeaderCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_SUBHEADER_FILL } };
  venueHeaderCell.border = { top: XL_THIN_BORDER, bottom: { style: 'medium', color: { argb: 'FF004F4F' } }, left: XL_THIN_BORDER, right: XL_THIN_BORDER };
  XL_DAY_NAMES.forEach((_, d) => {
    const base = 2 + d * XL_BLOCK_COLS;
    ['Name', 'Start', 'Finish', 'Total'].forEach((lbl, i) => {
      const cell = ws.getCell(2, base + i);
      cell.value = lbl;
      cell.font = { bold: true, color: { argb: XL_SUBHEADER_TEXT } };
      cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_SUBHEADER_FILL } };
      cell.alignment = { horizontal: 'center' };
      cell.border = {
        top: XL_THIN_BORDER, bottom: { style: 'medium', color: { argb: 'FF004F4F' } },
        left: i === 0 ? XL_DAY_BORDER : XL_THIN_BORDER, right: XL_THIN_BORDER,
      };
    });
  });

  let r = 3;
  for (const [locName, info] of byLoc) {
    const blockHeight = Math.max(1, ...info.days.map(d => d.length));
    const startRow = r;
    for (let i = 0; i < blockHeight; i++) {
      const rowIdx = startRow + i;
      const zebra = i % 2 === 1;
      info.days.forEach((entries, d) => {
        const entry = entries[i];
        const base = 2 + d * XL_BLOCK_COLS;
        const nameCell   = ws.getCell(rowIdx, base);
        const startCell  = ws.getCell(rowIdx, base + 1);
        const finishCell = ws.getCell(rowIdx, base + 2);
        const totalCell  = ws.getCell(rowIdx, base + 3);
        if (entry) {
          nameCell.value = entry.name;
          nameCell.font = { bold: true };
          startCell.value = _excelTimeFraction(entry.start);
          startCell.numFmt = 'hh:mm';
          finishCell.value = _excelTimeFraction(entry.end);
          finishCell.numFmt = 'hh:mm';
          totalCell.value = Math.round(entry.hours * 100) / 100;
        }
        [nameCell, startCell, finishCell, totalCell].forEach((cell, ci) => {
          cell.border = {
            top: XL_THIN_BORDER, bottom: XL_THIN_BORDER,
            left: ci === 0 ? XL_DAY_BORDER : XL_THIN_BORDER, right: XL_THIN_BORDER,
          };
          if (zebra) cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_ALT_ROW_FILL } };
        });
      });
      r++;
    }

    if (blockHeight > 1) ws.mergeCells(startRow, 1, startRow + blockHeight - 1, 1);
    const venueCell = ws.getCell(startRow, 1);
    venueCell.value = locName;
    venueCell.font = { bold: true, color: { argb: XL_SUBHEADER_TEXT } };
    venueCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_SUBHEADER_FILL } };
    venueCell.alignment = { horizontal: 'center', vertical: 'middle', wrapText: true };
    for (let rr = startRow; rr < startRow + blockHeight; rr++) {
      ws.getCell(rr, 1).border = { top: XL_THIN_BORDER, bottom: XL_THIN_BORDER, left: XL_THIN_BORDER, right: XL_THIN_BORDER };
    }
  }

  ws.views = [{ state: 'frozen', xSplit: 1, ySplit: 2 }];
  return ws;
}

function _buildPayrollHrSheet(wb, rows, profileById) {
  const ws = wb.addWorksheet('Payroll');
  ws.columns = [{ width: 26 }, { width: 16 }, { width: 16 }, { width: 14 }, { width: 16 }];

  const headerRow = ws.addRow(['Name', 'NI', 'UTR', 'Badge', 'Right to Work']);
  headerRow.eachCell(cell => {
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_HEADER_FILL } };
    cell.alignment = { horizontal: 'center' };
    cell.border = { top: XL_THIN_BORDER, bottom: XL_THIN_BORDER, left: XL_THIN_BORDER, right: XL_THIN_BORDER };
  });
  headerRow.height = 20;

  const seen = new Map();
  rows.forEach(r => {
    if (r.userId == null || seen.has(r.userId)) return;
    const p = profileById[r.userId];
    seen.set(r.userId, [r.name, p?.ni || '', p?.utr || '', p?.badge || '', p?.right_to_wrk || '']);
  });
  [...seen.values()].forEach((vals, i) => {
    const row = ws.addRow(vals);
    row.getCell(1).font = { bold: true };
    const zebra = i % 2 === 1;
    row.eachCell({ includeEmpty: true }, cell => {
      cell.border = { top: XL_THIN_BORDER, bottom: XL_THIN_BORDER, left: XL_THIN_BORDER, right: XL_THIN_BORDER };
      if (zebra) cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: XL_ALT_ROW_FILL } };
    });
  });

  ws.views = [{ state: 'frozen', ySplit: 1 }];
  return ws;
}

window.rbExportRota = async function() {
  if (!_currentRota) return;
  if (!_isPublished()) {
    if (window.showToast) window.showToast('Only published rotas can be exported.');
    return;
  }
  const btn = document.getElementById('rb-header-export-btn');
  const origHtml = btn?.innerHTML || '';
  if (btn) { btn.disabled = true; btn.textContent = 'Exporting…'; }

  try {
    const rows = _collectExportRows();
    const staffIds = [...new Set(rows.map(r => r.userId).filter(id => id != null))];
    const profileById = {};
    const BATCH = 10;
    for (let i = 0; i < staffIds.length; i += BATCH) {
      const batch = staffIds.slice(i, i + BATCH);
      const results = await Promise.allSettled(batch.map(id => fetchUserById(id)));
      results.forEach((res, idx) => {
        if (res.status === 'fulfilled') profileById[batch[idx]] = normaliseFullProfile(res.value);
      });
    }

    const wb = new window.ExcelJS.Workbook();
    wb.creator = 'Melcombe Portal';
    wb.created = new Date();
    _buildRotaSheet(wb, rows);
    _buildPayrollHrSheet(wb, rows, profileById);

    const buf = await wb.xlsx.writeBuffer();
    const blob = new Blob([buf], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `${(_currentRota.name || 'rota').replace(/[^a-z0-9_-]+/gi, '_')}.xlsx`;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
  } catch (e) {
    if (window.showToast) window.showToast('Export failed — ' + (e.message || ''));
  } finally {
    if (btn) { btn.disabled = false; btn.innerHTML = origHtml; }
  }
};
