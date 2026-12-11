import { openModal, closeModal, convertLocalToUKISO, parseUKDate } from '../utils.js';
import { showConfirm } from '../ui.js';
import { fetchLocations, searchLocations } from '../api/locations-api.js';
import { fetchAllStaff, fetchUserById } from '../api/staff-api.js';
import { normaliseFullProfile } from '../staff/staff-detail.js';
import {
  fetchRotasByMonth, createRota, fetchRotaDetail, deleteRota, createRotaShift, deleteRotaShift,
  assignStaffToRotaShift, unassignStaffFromRotaShift, publishRota,
  createRotaShiftPublished, cancelRotaShiftPublished, editRotaShiftPublished,
  assignStaffToRotaShiftPublished, cancelStaffFromRotaShiftPublished,
} from '../api/rota-api.js';

/* ══════════════════════════════════════════════════════════════════
   ROTA PAGE  —  faithful port of rota_builder.html
   List, create, open, add-shift, delete-shift, assign/unassign staff,
   and publish are all real now — the builder is a live editor for a
   rota's actual shift blocks (venue, time, description, staff). Every
   mutation always POSTs/DELETEs to the server and re-fetches (no
   optimistic local mutation), so the grid never drifts from server
   truth. Publishing does NOT lock the rota — shifts and staff stay
   fully editable afterward, and any change made post-publish is live
   for staff immediately (see _isPublished/_applyReadOnlyState, which
   only gates re-publishing and the warning banner). Shift templates
   remain a purely client-side library (persisted in localStorage):
   they label/group real shift blocks that happen to match a known
   time-of-day, and optionally prefill the Add-shift form's times —
   creating one never touches the rota.
   ══════════════════════════════════════════════════════════════════ */

// ── CONSTANTS ─────────────────────────────────────────────────────
const DAYS       = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
const DAYS_FULL  = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
const MONTHS     = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
const MONTHS_FUL = ['January','February','March','April','May','June',
                    'July','August','September','October','November','December'];

const ROTAS_KEY     = 'melcombe_rotas';
const TEMPLATES_KEY = 'melcombe_rota_templates';
// GET /rota/rotas/{id} doesn't echo a shift's description back, so the text
// typed into the Add-shift form is cached locally (keyed by the server's
// rota_shift_id, learned from the create response) purely so this browser
// can keep showing it instead of falling back to ordinal naming.
const SHIFT_DESC_KEY = 'melcombe_rota_shift_descriptions';

// Month strip spans this many months either side of the current month
// (a long, horizontally-scrollable strip like the Shifts date strip).
const MONTH_BEFORE = 12;
const MONTH_AFTER  = 12;

// Real venues, fetched from the Locations API (see _loadLocations below).
// The API has no color field, so one is derived deterministically per id.
let _locations = [];

const DEFAULT_TEMPLATES = [
  { id:'late',      name:'Late night',    start:'22:00', end:'04:00', color:'#185FA5' },
  { id:'evening',   name:'Evening',       start:'17:00', end:'01:00', color:'#3B6D11' },
  { id:'early-eve', name:'Early evening', start:'16:30', end:'22:30', color:'#993C1D' },
  { id:'daytime',   name:'Daytime',       start:'09:00', end:'19:30', color:'#6B35A0' },
  { id:'midnight',  name:'Midnight',      start:'00:00', end:'05:30', color:'#993556' },
];

const TPL_COLORS = ['#185FA5','#3B6D11','#993C1D','#6B35A0','#993556','#0F6E56','#A32D2D','#BA7517'];

// Real staff, fetched from the Staff API (see _loadStaff below) — replaces
// the old hardcoded name list. Assigning to a shift needs a real user_id,
// which a plain name string never had.
let _allStaff = []; // [{ id, name }]

let _staffLoadPromise = null; // in-flight/completed _loadStaff() call, so callers can await it once

// fetchStaffByStatus('active') 500s on the live backend, so this uses
// fetch_all_staff instead (fetchAllStaff walks every page of it) — same
// roster the Staff page's own tabs are built on, just not status-filtered.
// Kept sorted A→Z, so the Assign panel's list is alphabetical the moment it
// opens with no search typed yet.
function _loadStaff() {
  _staffLoadPromise = (async () => {
    try {
      const raw = await fetchAllStaff();
      _allStaff = raw
        .map(s => ({ id: s.id, name: s.full_name?.trim() || `Staff ${s.id}` }))
        .sort((a, b) => a.name.localeCompare(b.name));
    } catch (e) {
      _staffLoadPromise = null; // allow a later call to retry instead of replaying the same rejection
      throw e;
    }
  })();
  return _staffLoadPromise;
}

// ── STATE ─────────────────────────────────────────────────────────
let _monthOffset  = 0;
let _activeCell   = null;
let _rotas        = {};      // id → rota record   (persisted)
let _templates    = [];      // shift templates    (persisted)
let _currentRota  = null;    // rota open in the builder
let _rota         = {};      // alias of _currentRota.grid while builder is open
let _sidebarOn    = true;
// Staff removed/cancelled by this browser this session, keyed by
// rotaShiftId → Set<userId>. GET /rota/rotas/{id} was observed to still
// return a "removed" person in the shift's staff array right after a
// successful unassign/cancel call (a fresh no-store fetch, so not a
// browser-cache issue — looks like backend lag or a real gap in that
// endpoint). This is a client-side safety net: every refetch defensively
// filters these back out regardless of what the server says, so the UI
// never appears to silently ignore the action. Cleared for a given
// (shift, user) pair the moment they're assigned again.
const _locallyRemovedStaff = new Map();

function _markStaffLocallyRemoved(rotaShiftId, userId) {
  if (!_locallyRemovedStaff.has(rotaShiftId)) _locallyRemovedStaff.set(rotaShiftId, new Set());
  _locallyRemovedStaff.get(rotaShiftId).add(userId);
}

function _clearStaffLocallyRemoved(rotaShiftId, userId) {
  _locallyRemovedStaff.get(rotaShiftId)?.delete(userId);
}

// Staff picked (but not yet submitted) in the Assign panel's search list —
// an admin can select several people, then submit them all in one go
// (looped POSTs, one per selected user_id). Reset whenever the panel opens
// for a different shift or is closed.
let _pendingAssignIds = new Set();

// Which shift the Shift Detail modal (opened by clicking a grid card) is
// currently showing, and the staff picked-but-not-yet-submitted there —
// entirely separate from _activeCell/_pendingAssignIds above, which belong
// to the slide-in Assign panel (a different, still-independent entry point
// reachable from the same card's "Assign" button).
let _detailRotaShiftId = null;
let _detailLocId       = null;
let _detailPendingIds  = new Set();

// ── LOCALSTORAGE STORE ────────────────────────────────────────────
function _loadRotas() {
  try { _rotas = JSON.parse(localStorage.getItem(ROTAS_KEY)) || {}; }
  catch { _rotas = {}; }
}

function _saveRotas() {
  localStorage.setItem(ROTAS_KEY, JSON.stringify(_rotas));
}

function _loadTemplates() {
  try { _templates = JSON.parse(localStorage.getItem(TEMPLATES_KEY)); }
  catch { _templates = null; }
  if (!Array.isArray(_templates) || !_templates.length) {
    _templates = DEFAULT_TEMPLATES.map(t => ({ ...t }));
    _saveTemplates();
  }
}

function _saveTemplates() {
  localStorage.setItem(TEMPLATES_KEY, JSON.stringify(_templates));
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

// Location colors — API has none, so one is assigned per id the first time
// it's seen (here, or when a rota references a venue outside the general
// list — see _detailToGrid) and never reassigned. Stepping the hue by the
// golden angle each time guarantees no two locations ever collide, however
// many there are, while each location's own color stays stable for the
// whole session.
const _locationColors = new Map(); // id (string) → hex color
function _colorForLocation(id) {
  const key = String(id);
  if (!_locationColors.has(key)) {
    const hue = (_locationColors.size * 137.508) % 360; // golden angle
    _locationColors.set(key, _hslToHex(hue, 60, 40));
  }
  return _locationColors.get(key);
}

function _hslToHex(h, s, l) {
  s /= 100; l /= 100;
  const k = n => (n + h / 30) % 12;
  const a = s * Math.min(l, 1 - l);
  const f = n => l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1)));
  const toHex = x => Math.round(255 * x).toString(16).padStart(2, '0');
  return `#${toHex(f(0))}${toHex(f(8))}${toHex(f(4))}`;
}

// Fetch real venues and derive a stable, unique color per id.
async function _loadLocations() {
  const raw = await fetchLocations();
  _locations = raw.map(l => ({
    id:    l.id,
    name:  l.place_name || `Location ${l.id}`,
    color: _colorForLocation(l.id),
  }));
}

function _mondayOf(d) {
  const m = new Date(d);
  const dow = m.getDay(); // 0=Sun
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

// Rotas must always run Monday -> Sunday (a full 7-day week).
function _isMonday(dateStr) {
  return new Date(dateStr + 'T00:00:00').getDay() === 1;
}

// Which Monday of its own calendar month a rota's start date is (the 1st,
// 2nd, 3rd... Monday) — used for the auto-generated title, e.g. "Rota for
// week 2 in July 2026". d is always a Monday (enforced by _isMonday above).
function _weekOfMonth(d) {
  let count = 0;
  const cur = new Date(d.getFullYear(), d.getMonth(), 1);
  while (cur <= d) {
    if (cur.getDay() === 1) count++;
    cur.setDate(cur.getDate() + 1);
  }
  return count;
}

// A published rota stays fully editable (add/delete shifts, assign/remove
// staff all still work) — publishing only means the change is now visible
// to staff, not that the admin is locked out. This only gates the Publish
// button itself (no point re-publishing) and the warning banner text.
function _isPublished() {
  return _currentRota?.status === 'published';
}

// Updates the Publish button to match the open rota's status. Called after
// every fetch of rota detail.
function _applyReadOnlyState() {
  const pub = _isPublished();

  const pubBtn = document.getElementById('rb-header-publish-btn');
  if (pubBtn) {
    pubBtn.disabled = pub;
    pubBtn.style.opacity = pub ? '0.5' : '';
    pubBtn.style.cursor = pub ? 'not-allowed' : '';
    pubBtn.innerHTML = pub
      ? `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><polyline points="20 6 9 17 4 12"/></svg>Published`
      : `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><line x1="22" y1="2" x2="11" y2="13"/><polygon points="22 2 15 22 11 13 2 9 22 2"/></svg>Publish`;
  }

  // Export to Excel only makes sense once the rota is finalised.
  const exportBtn = document.getElementById('rb-header-export-btn');
  if (exportBtn) exportBtn.style.display = pub ? '' : 'none';

  // DELETE /rota/rotas/{id} is confirmed draft-only server-side — hide the
  // option entirely the moment a rota is published, same pattern as Export.
  const deleteBtn = document.getElementById('rb-header-delete-btn');
  if (deleteBtn) deleteBtn.style.display = pub ? 'none' : '';
}

// Offset (in months) of a given date's month from the current calendar month.
function _monthOffsetForDate(d) {
  const today = new Date();
  return (d.getFullYear() - today.getFullYear()) * 12 + (d.getMonth() - today.getMonth());
}

// ── ENTRY POINT ──────────────────────────────────────────────────
export async function renderRotaPage() {
  // Shift templates are no longer used anywhere in the UI, so this no
  // longer needs to load (uncomment to re-enable the template library):
  // _loadTemplates();

  // Default to the month that holds the current week (its Monday can fall in
  // the previous calendar month), so the live rota is visible on open.
  _monthOffset = _monthOffsetForDate(_mondayOf(new Date()));
  _activeCell  = null;
  _currentRota = null;
  _sidebarOn   = true;

  _showList();
  _renderMonthTabs();
  _scrollMonthIntoView();

  const listEl = document.getElementById('rota-list-grid');
  if (listEl) {
    listEl.innerHTML = `
      <div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--text-3);font-size:14px">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
             style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle">
          <path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/>
        </svg>Loading locations…
      </div>`;
  }

  try {
    await _loadLocations();
  } catch (e) {
    if (listEl) {
      listEl.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--red);font-size:14px">Failed to load locations — ${e.message}</div>`;
    }
    return;
  }

  // Non-fatal: only needed once the builder's Assign panel is opened, so a
  // failure here shouldn't block the rota list itself from rendering.
  _loadStaff().catch(e => console.error('Failed to load staff list', e));

  await _loadAndRenderMonth();
}

// ── VIEW SWITCHING ────────────────────────────────────────────────
function _showList() {
  const listEl    = document.getElementById('rota-list-view');
  const builderEl = document.getElementById('rota-builder-view');
  const contentEl = document.getElementById('content');

  if (!listEl || !builderEl) return;

  listEl.style.display    = '';
  builderEl.style.display = 'none';

  if (contentEl) {
    contentEl.style.padding  = '';
    contentEl.style.overflow = '';
    contentEl.style.position = '';
  }
}

function _showBuilder() {
  const listEl    = document.getElementById('rota-list-view');
  const builderEl = document.getElementById('rota-builder-view');
  const contentEl = document.getElementById('content');

  if (!listEl || !builderEl) return;

  listEl.style.display    = 'none';
  builderEl.style.display = 'flex';  // flex so flex children work

  if (contentEl) {
    contentEl.style.padding  = '0';
    contentEl.style.overflow = 'hidden';
    contentEl.style.position = 'relative';
  }
}

// ── MONTH TABS ────────────────────────────────────────────────────
function _renderMonthTabs() {
  const el = document.getElementById('rota-month-tabs');
  if (!el) return;
  const today = new Date();
  const selectedMonth = new Date(today.getFullYear(), today.getMonth() + _monthOffset, 1);
  let html = '';
  for (let i = -MONTH_BEFORE; i <= MONTH_AFTER; i++) {
    const d    = new Date(today.getFullYear(), today.getMonth() + i, 1);
    const mName = MONTHS[d.getMonth()];
    const yr    = d.getFullYear();
    const active = i === _monthOffset ? 'active' : '';
    html += `<button type="button" class="shift-date-tab rota-month-tab ${active}"
                     onclick="window.rotaSetMonth(${i})" data-off="${i}">
               <span class="sdt-num">${mName}</span>
               <span class="sdt-month">${yr}</span>
             </button>`;
  }
  el.innerHTML = html;

  const monthPicker = document.getElementById('rota-month-picker');
  if (monthPicker) {
    const formatMonth = offset => {
      const date = new Date(today.getFullYear(), today.getMonth() + offset, 1);
      return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;
    };
    monthPicker.value = formatMonth(_monthOffset);
    monthPicker.min = formatMonth(-MONTH_BEFORE);
    monthPicker.max = formatMonth(MONTH_AFTER);
    monthPicker.onchange = () => {
      const [year, month] = monthPicker.value.split('-').map(Number);
      if (!year || !month) return;
      window.rotaSetMonth((year - today.getFullYear()) * 12 + month - 1 - today.getMonth());
    };
  }
}

// Centre the active month tab in the horizontally-scrolling strip.
// Deferred a frame so the page-transition transform doesn't skew the math.
function _scrollMonthIntoView() {
  requestAnimationFrame(() => {
    const active = document.querySelector('#rota-month-tabs .rota-month-tab.active');
    active?.scrollIntoView({ inline: 'center', block: 'nearest' });
  });
}

window.rotaSetMonth = function(offset) {
  _monthOffset = offset;
  _renderMonthTabs();
  _scrollMonthIntoView();
  _loadAndRenderMonth();
};

// ‹ › arrow buttons: scroll the month strip left/right.
window.rotaScrollMonths = function(dir) {
  const tabs = document.getElementById('rota-month-tabs');
  tabs?.scrollBy({ left: dir * 260, behavior: 'smooth' });
};

// ── ROTA LIST (real data — GET /rota/rotas?month=&year=) ──────────
let _apiRotas   = [];  // rotas for the month currently on screen
let _listReqGen = 0;   // race-guard: only the latest month request may render

// A rota's month is determined by its week_start; convert an offset from the
// current month into the {month(1-indexed), year} the API expects.
function _monthYearForOffset(offset) {
  const d = new Date(new Date().getFullYear(), new Date().getMonth() + offset, 1);
  return { month: d.getMonth() + 1, year: d.getFullYear() };
}

async function _loadAndRenderMonth() {
  const gen = ++_listReqGen;
  const grid = document.getElementById('rota-list-grid');
  if (grid) {
    grid.innerHTML = `
      <div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--text-3);font-size:14px">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
             style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle">
          <path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/>
        </svg>Loading rotas…
      </div>`;
  }

  const { month, year } = _monthYearForOffset(_monthOffset);
  let rotas;
  try {
    rotas = await fetchRotasByMonth(month, year);
  } catch (e) {
    if (gen !== _listReqGen) return; // a newer month was requested meanwhile
    if (grid) {
      grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--red);font-size:14px">Failed to load rotas — ${e.message}</div>`;
    }
    return;
  }
  if (gen !== _listReqGen) return; // stale response, a later month already requested

  _apiRotas = (Array.isArray(rotas) ? rotas : []).sort((a, b) => a.week_start.localeCompare(b.week_start));
  _renderRotaList();
}

// Rotas can now have any end date (not always start+6), so this must use
// the rota's own week_end rather than assuming a fixed 7-day span.
function _fmtRange(weekStartIso, weekEndIso) {
  const d1 = new Date(weekStartIso + 'T00:00:00');
  const d2 = weekEndIso ? new Date(weekEndIso + 'T00:00:00') : (() => { const d = new Date(d1); d.setDate(d1.getDate() + 6); return d; })();
  return `${d1.getDate()} ${MONTHS[d1.getMonth()]} – ${d2.getDate()} ${MONTHS[d2.getMonth()]}`;
}

function _renderRotaList() {
  const grid = document.getElementById('rota-list-grid');
  if (!grid) return;

  if (!_apiRotas.length) {
    const today   = new Date();
    const d       = new Date(today.getFullYear(), today.getMonth() + _monthOffset, 1);
    const mStr    = MONTHS_FUL[d.getMonth()] + ' ' + d.getFullYear();
    grid.innerHTML = `
      <div class="rota-empty-state">
        <div class="rota-empty-icon">
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
            <rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/>
          </svg>
        </div>
        <div class="rota-empty-title">No rotas for ${mStr}</div>
        <div class="rota-empty-sub">Create a new rota to get started for this month.</div>
        <button class="btn btn-primary btn-sm" onclick="window.openCreateRotaModal()">+ Create rota</button>
      </div>`;
    return;
  }

  grid.innerHTML = _apiRotas.map(r => {
    const { color, bg, label } = _statusStyle(r.status);
    const accent = r.status === 'published' ? '#038992' : '#BA7517';
    // DELETE /rota/rotas/{id} is confirmed draft-only server-side — no
    // delete affordance at all once a rota is published.
    const delBtn = r.status === 'published' ? '' : `
        <button class="rota-card-del" title="Delete this draft rota" onclick="event.stopPropagation(); window.rotaDeleteDraft('${r.id}', '${r.name.replace(/'/g, "\\'")}')">
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>
        </button>`;
    return `
      <div class="rota-card" onclick="window.rotaOpenBuilder('${r.id}')" role="button" tabindex="0">
        <div class="rota-card-accent" style="background:${accent}"></div>
        ${delBtn}
        <div class="rota-card-body">
          <div class="rota-card-title">${r.name}</div>
          <div class="rota-card-date">${_fmtRange(r.week_start, r.week_end)}</div>
          <div class="rota-card-footer">
            <span class="rota-status-badge" style="color:${color};background:${bg}">${label}</span>
          </div>
        </div>
        <div class="rota-card-arrow">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><path d="M9 18l6-6-6-6"/></svg>
        </div>
      </div>`;
  }).join('');
}

// ── DELETE DRAFT ROTA (real — DELETE /rota/rotas/{id}, draft-only) ────
window.rotaDeleteDraft = function(rotaId, rotaName) {
  showConfirm({
    title: 'Delete this rota?',
    message: `"${rotaName}" and every shift/assignment in it will be permanently deleted. This can't be undone.`,
    confirmLabel: 'Delete rota',
    variant: 'danger',
    onConfirm: async () => {
      try {
        await deleteRota(rotaId);
        if (window.showToast) window.showToast('Rota deleted');
        await _loadAndRenderMonth();
      } catch (e) {
        if (window.showToast) window.showToast('Failed to delete rota — ' + (e.message || ''));
      }
    },
  });
};

// Same delete, triggered from inside the builder itself (draft rotas only,
// gated in _applyReadOnlyState) — closes the builder and returns to the
// (refreshed) list on success, since there's nothing left to show.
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
        window.rbClose();
        await _loadAndRenderMonth();
      } catch (e) {
        if (window.showToast) window.showToast('Failed to delete rota — ' + (e.message || ''));
      }
    },
  });
};

// Confirmed: a rota's status is only ever 'draft' or 'published'.
function _statusStyle(status) {
  if (status === 'published') return { color:'#0a6640', bg:'#e6f4ee', label:'Published' };
  return { color:'#8a5c00', bg:'#fff8e1', label:'Draft' };
}

// ── CREATE ROTA MODAL (real — POST /rota/create-rota) ─────────────
window.openCreateRotaModal = function() {
  const t  = document.getElementById('cr-title');
  const d  = document.getElementById('cr-date');
  const d2 = document.getElementById('cr-end-date');
  const e  = document.getElementById('cr-error');
  if (t)  t.value  = '';
  if (d)  d.value  = '';
  if (d2) d2.value = '';
  if (e) { e.style.display = 'none'; e.textContent = ''; }
  openModal('modal-create-rota');
};

// Rotas always run Monday -> Sunday, so the End date isn't independently
// pickable — it's the read-only Sunday that follows whatever Monday the
// user selects. A non-Monday start is rejected here (not auto-corrected),
// matching the same "reject, don't silently guess" behavior as the
// Add-shift form's out-of-week validation.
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
    // Jump to (and refresh) the month the new rota's week falls in, so it's
    // immediately visible. Opening its builder isn't wired up yet (§ note above).
    window.rotaSetMonth(_monthOffsetForDate(start));
  } catch (e) {
    showErr(e.message || 'Failed to create rota. Please try again.');
  } finally {
    if (btn) { btn.textContent = 'Create rota'; btn.disabled = false; }
  }
};

// ── OPEN / CLOSE BUILDER (real — GET /rota/rotas/{id}) ─────────────
window.rotaOpenBuilder = async function(rotaId) {
  _sidebarOn   = true;
  _currentRota = null;
  _rota        = {};

  _showBuilder();

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = 'Loading…';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) badgeEl.style.display = 'none';

  const sb = document.getElementById('rb-sidebar');
  if (sb) sb.classList.remove('rb-sidebar-hidden');
  const lbl = document.getElementById('rb-sidebar-lbl');
  if (lbl) lbl.textContent = 'Hide sidebar';

  // Show the "Weekly rota" tab as active immediately (view flip only — the
  // grid itself renders once real data has loaded, below, to avoid a flash
  // of stale/empty content).
  document.querySelectorAll('#rb-tabs .rb-tab').forEach(t => t.classList.remove('active'));
  document.querySelector('#rb-tabs [data-view="rota"]')?.classList.add('active');
  document.querySelectorAll('.rb-view').forEach(v => { v.classList.remove('rb-view-active'); v.style.display = 'none'; });
  const rotaView = document.getElementById('rb-view-rota');
  if (rotaView) { rotaView.classList.add('rb-view-active'); rotaView.style.display = 'block'; }

  const gridEl = document.getElementById('rb-rota-grid');
  if (gridEl) {
    gridEl.innerHTML = `<div style="text-align:center;padding:60px 0;color:#6b6b65;font-size:14px">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>Loading rota…
    </div>`;
  }
  const summaryEl = document.getElementById('rb-summary-pills');
  if (summaryEl) summaryEl.innerHTML = '';

  let detail;
  try {
    detail = await fetchRotaDetail(rotaId);
  } catch (e) {
    if (tEl) tEl.textContent = 'Failed to load rota';
    if (gridEl) gridEl.innerHTML = `<div style="text-align:center;padding:60px 0;color:#c0392b;font-size:14px">Failed to load rota — ${e.message}</div>`;
    return;
  }

  _applyRotaDetail(detail);
};

// Shared by the initial builder open and by any lighter-weight refresh (e.g.
// after assigning/unassigning staff, where the assign panel should stay
// open) — applies a freshly-fetched rota detail to all the on-screen state.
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
    const { color, bg, label } = _statusStyle(detail.status);
    badgeEl.textContent = label;
    badgeEl.style.cssText = `margin-left:8px;color:${color};background:${bg};display:inline-block`;
  }

  _renderBuilderSidebar();
  _renderSummary();
  _renderRotaGrid();
  _applyReadOnlyState();
}

// Refetch the open rota and re-apply it without resetting the tab/scaffold
// or closing the Assign panel — used after assign/unassign so an admin can
// add several staff to the same shift back-to-back.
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

window.rbClose = function() {
  window.rbClosePanel();
  _currentRota = null;
  _showList();
  _renderRotaList();
};

window.rbToggleSidebar = function() {
  _sidebarOn = !_sidebarOn;
  const sb  = document.getElementById('rb-sidebar');
  const lbl = document.getElementById('rb-sidebar-lbl');
  if (sb) {
    if (_sidebarOn) sb.classList.remove('rb-sidebar-hidden');
    else            sb.classList.add('rb-sidebar-hidden');
  }
  if (lbl) lbl.textContent = _sidebarOn ? 'Hide sidebar' : 'Show sidebar';
};

// rbPublish is defined further below, alongside the other real rota-shift
// mutation handlers (add/delete/assign) — see the "PUBLISH" section.

// ── TAB SWITCHING ─────────────────────────────────────────────────
window.rbSwitchTab = function(viewId, btn) {
  _activateTab(viewId, btn);
};

function _activateTab(viewId, btn) {
  // Deactivate all tabs
  document.querySelectorAll('#rb-tabs .rb-tab').forEach(t => t.classList.remove('active'));
  if (btn) btn.classList.add('active');

  // Deactivate all views
  document.querySelectorAll('.rb-view').forEach(v => {
    v.classList.remove('rb-view-active');
    v.style.display = 'none';
  });

  // Activate target view
  const view = document.getElementById('rb-view-' + viewId);
  if (view) {
    view.classList.add('rb-view-active');
    view.style.display = 'block';
  }

  if (viewId === 'rota')      _renderRotaGrid();
  if (viewId === 'staff')     _renderStaffGrid();
  if (viewId === 'templates') _renderTemplates();
}

// ── HELPERS ───────────────────────────────────────────────────────
function _initials(name) {
  return name.split(' ').slice(0, 2).map(w => w[0] || '').join('').toUpperCase();
}

function _calcHours(s, e) {
  if (!s || !e) return 0;
  const [sh, sm] = s.split(':').map(Number);
  const [eh, em] = e.split(':').map(Number);
  let diff = (eh * 60 + em) - (sh * 60 + sm);
  if (diff < 0) diff += 24 * 60;
  return diff / 60;
}

function _getWeekDates() {
  const mon = _currentRota
    ? new Date(_currentRota.weekStart + 'T00:00:00')
    : _mondayOf(new Date());
  return DAYS.map((_, i) => { const d = new Date(mon); d.setDate(mon.getDate() + i); return d; });
}

function _fmtDate(d) { return d.getDate() + ' ' + MONTHS[d.getMonth()]; }

// Weekday name from the date's own getDay() — NOT from a fixed array
// position — so it's correct even when a rota's week_start isn't a Monday
// (Phase 6 allows any start date; DAYS[0..6] is a display order, not a
// weekday lookup table).
const _WEEKDAY_SHORT = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
function _fmtDayDate(d) { return `${_WEEKDAY_SHORT[d.getDay()]} ${_fmtDate(d)}`; }

// '22:30' → '10:30 PM' — the grid always stores 24h "HH:MM" (that's what the
// <input type=time> / datetime-local fields need); this is display-only.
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

// Numeric shift naming ("Shift 1", "Shift 2", ...) — see _renderRotaGrid,
// which sorts a location's shifts by start datetime first so the numbering
// is always chronological. The real description is never shown on the card
// (it can be long free text) — only visible/editable via the Add-shift form.
function _ordinalShiftName(index) {
  return `Shift ${index + 1}`;
}

// Real assignment data returns staff as objects, so identity must be
// compared by id, not name — two staff can share a name, and a plain string
// was never guaranteed to begin with. Tolerant of a couple of likely shapes
// ({id,...} vs {user_id,...} vs a nested {user:{...}}) since the exact field
// name isn't pinned down by the API docs.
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

// A published rota's "cancel" (PATCH) is a status change server-side, not a
// delete — the shift keeps returning from GET, just with a changed status.
// Exact casing/spelling isn't confirmed against a live cancelled response,
// so this matches loosely (cancelled/canceled, either case).
function _isCancelled(status) {
  return typeof status === 'string' && /^cancell?ed$/i.test(status.trim());
}

// A single staff assignment can be cancelled independently of the shift
// itself (PATCH .../staff/{userId}/cancel is a separate action from
// PATCH .../cancel on the whole shift) — so a struck-through name has to be
// driven by that person's own status, not just the shift's. Field name
// isn't confirmed against a live cancelled-assignment response, so this
// checks a couple of likely spots defensively.
function _isStaffCancelled(st) {
  if (!st || typeof st !== 'object') return false;
  return _isCancelled(st.status) || _isCancelled(st.assignment_status) || _isCancelled(st.staff_status);
}

function _staffShifts(userId) {
  let shifts = 0, hours = 0;
  _locations.forEach(loc => (_rota[loc.id] || []).forEach(s => {
    if ((s.staff || []).some(st => _staffId(st) === userId)) { shifts++; hours += _calcHours(s.start, s.end); }
  }));
  return { shifts, hours };
}

// "shifts"/"hours" count every real shift block once (not once per day it
// touches) regardless of staffing. "staff" is the count of distinct people
// actually assigned (real data now that staff assignment is wired up).
function _getTotals() {
  const staffSet = new Set();
  let totalShifts = 0, totalHours = 0;
  _locations.forEach(loc => (_rota[loc.id] || []).forEach(s => {
    totalShifts++;
    totalHours += _calcHours(s.start, s.end);
    (s.staff || []).forEach(st => staffSet.add(_staffId(st)));
  }));
  return { staff: staffSet.size, shifts: totalShifts, hours: Math.round(totalHours) };
}

function _locStaffCount(locId) {
  const set = new Set();
  (_rota[locId] || []).forEach(s => (s.staff || []).forEach(st => set.add(_staffId(st))));
  return set.size;
}

// ── DETAIL → GRID TRANSFORM (GET /rota/rotas/{id} → the { [locId]: { [day]: [...] } }
// grid shape the render functions below already expect) ───────────
// Convert ISO timestamp from the server into UK wall-clock time HH:MM (Europe/London)
function _isoToHHMM(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  if (!d) {
    const m = /T(\d{2}):(\d{2})/.exec(iso);
    return m ? `${m[1]}:${m[2]}` : '';
  }
  const parts = new Intl.DateTimeFormat('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
    timeZone: 'Europe/London'
  }).formatToParts(d);
  const hh = parts.find(p => p.type === 'hour')?.value || '00';
  const mm = parts.find(p => p.type === 'minute')?.value || '00';
  return `${hh}:${mm}`;
}

// Convert ISO timestamp from the server into UK wall-clock date YYYY-MM-DD (Europe/London)
function _isoToDateStr(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  if (!d) {
    const m = /^(\d{4}-\d{2}-\d{2})T/.exec(iso);
    return m ? m[1] : '';
  }
  const parts = new Intl.DateTimeFormat('en-CA', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    timeZone: 'Europe/London'
  }).formatToParts(d);
  const yyyy = parts.find(p => p.type === 'year')?.value;
  const mm = parts.find(p => p.type === 'month')?.value;
  const dd = parts.find(p => p.type === 'day')?.value;
  return `${yyyy}-${mm}-${dd}`;
}

// Map a real shift's time-of-day onto a known template (so it renders under
// a familiar row); fall back to a synthesized row keyed by the time itself
// (not the individual shift id) so two shifts on different days with the
// Transform GET /rota/rotas/{id} into { [locationId]: [...shifts] } — a
// flat, per-location list, one entry per real shift (no grouping/merging —
// each shift keeps its own date, so "First shift"/"Second shift" naming in
// _renderRotaGrid can order them chronologically and unambiguously delete
// exactly one).
function _detailToGrid(detail) {
  const grid = {};
  _locations.forEach(loc => { grid[loc.id] = []; });
  const descCache = _loadShiftDescs();

  (detail.locations || []).forEach(entry => {
    const loc = entry.location;
    if (!loc?.id) return;
    if (!grid[loc.id]) grid[loc.id] = [];
    // Venue referenced by this rota but missing from the general list
    // (e.g. inactive) — fold it in so it still renders correctly.
    if (!_locations.some(l => l.id === loc.id)) {
      _locations.push({ id: loc.id, name: loc.place_name || `Location ${loc.id}`, color: _colorForLocation(loc.id) });
    }
    const removedIds = _locallyRemovedStaff.get(entry.rota_shift_id);
    const rawStaff = Array.isArray(entry.staff) ? entry.staff : [];
    grid[loc.id].push({
      rotaShiftId:       entry.rota_shift_id,
      publishedShiftId:  entry.published_shift_id,
      shiftStatus:       entry.status,
      staff:             removedIds ? rawStaff.filter(st => !removedIds.has(_staffId(st))) : rawStaff,
      startIso:          entry.start,
      endIso:            entry.end,
      start:             _isoToHHMM(entry.start),
      end:               _isoToHHMM(entry.end),
      description:       entry.description || descCache[entry.rota_shift_id] || null,
    });
  });
  return grid;
}

// ── BUILDER SIDEBAR ───────────────────────────────────────────────
function _renderBuilderSidebar() {
  const st = document.getElementById('rb-sidebar-shifts');
  if (st) {
    st.innerHTML = _templates.map(t => `
      <div class="rb-shift-tmpl">
        <span class="rb-dot" style="background:${t.color}"></span>
        <span class="rb-shift-name">${t.name}</span>
        <span class="rb-shift-time">${t.start}–${t.end}</span>
      </div>`).join('');
  }
  const sl = document.getElementById('rb-sidebar-locations');
  if (sl) {
    // Only venues that actually have ≥1 real shift this week — same filter
    // as the grid itself (see _renderRotaGrid), so the sidebar never lists
    // a venue that isn't actionable this week.
    const staffedLocs = _locations.filter(loc => (_rota[loc.id] || []).length > 0);
    sl.innerHTML = staffedLocs.length ? staffedLocs.map(loc => `
      <div class="rb-loc-item">
        <span class="rb-loc-swatch" style="background:${loc.color}"></span>
        <span class="rb-loc-name">${loc.name}</span>
        <span class="rb-loc-count">${_locStaffCount(loc.id)}</span>
      </div>`).join('') : `<div style="padding:8px 10px;font-size:12px;color:#a0a099">No locations with shifts yet</div>`;
  }
}

// ── SUMMARY PILLS ─────────────────────────────────────────────────
function _renderSummary() {
  const t  = _getTotals();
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

// Builds a shift's column-header markup: the start–end TIME is the big,
// bold, eye-catching line (what you actually need at a glance); the
// ordinal name and date(s) are small supporting context above/below it.
// The end date is only shown when it differs from the start date
// (overnight/multi-day shifts) — same-day shifts stay compact.
// Reads the shift's own start/end ISO strings directly rather than
// indexing into the rota's 7-date week array by day-index — that lookup
// used to silently clamp (and mislabel) any shift dated outside the
// rota's own week onto the first/last day instead of showing its real date.
function _shiftHeaderHtml(name, s) {
  const startD  = new Date(_isoToDateStr(s.startIso) + 'T00:00:00');
  const endD    = new Date(_isoToDateStr(s.endIso) + 'T00:00:00');
  const sameDay = _isoToDateStr(s.startIso) === _isoToDateStr(s.endIso);
  // A standalone weekday pill (Mon/Tue/...) so which day(s) a shift falls on
  // reads at a glance, separate from the plain calendar date next to it.
  const dayTag = sameDay
    ? `<span class="rb-shift-day-tag">${_WEEKDAY_SHORT[startD.getDay()]}</span>`
    : `<span class="rb-shift-day-tag">${_WEEKDAY_SHORT[startD.getDay()]}→${_WEEKDAY_SHORT[endD.getDay()]}</span>`;
  const dateLabel = sameDay
    ? _fmtDate(startD)
    : `${_fmtDate(startD)} → ${_fmtDate(endD)}`;
  return `
    <span class="rb-shift-ordinal">${name}</span>
    <div class="rb-shift-time-pop">${_fmt12h(s.start)}<span class="rb-shift-time-sep">→</span>${_fmt12h(s.end)}</div>
    <div class="rb-shift-date-sub">${dayTag} ${dateLabel}</div>`;
}

// Counts shifts (across every location) by the calendar date they start on —
// feeds the Mon–Sun header row's per-day highlight/count (see _renderRotaGrid).
function _shiftCountsByDate() {
  const counts = {};
  Object.values(_rota).forEach(shifts => (shifts || []).forEach(s => {
    const day = _isoToDateStr(s.startIso);
    counts[day] = (counts[day] || 0) + 1;
  }));
  return counts;
}

// ── ROTA GRID ─────────────────────────────────────────────────────
// No more day-of-week grid — each location is a card containing a
// horizontally-scrolling strip of shift-columns (one per real shift,
// ordered chronologically). Each column's Assign button opens the real
// assign panel (see rbOpenAssignPanel) unless the rota is published, in
// which case Add/Delete/Assign controls are all hidden (read-only).
function _renderRotaGrid() {
  const wl = document.getElementById('rb-week-label');
  if (wl) wl.textContent = _getWeekLabel();

  const grid = document.getElementById('rb-rota-grid');
  if (!grid) return;

  // Only show venues that actually have ≥1 real shift this week — showing
  // every org venue regardless would be noisy and not actionable.
  const activeLocs = _locations.filter(loc => (_rota[loc.id] || []).length > 0);

  // Mon–Sun date strip pinned as the very first row of the grid — purely a
  // reference for which 7 calendar dates this rota's week actually spans;
  // location blocks below aren't laid out into day columns (see the
  // shift-strip-per-location model below), this is just always-visible context.
  // Each day also shows how many shifts (across every location) start on it,
  // and is highlighted whenever that count is >0.
  const dayCounts = _shiftCountsByDate();
  const weekRow = `<div class="rb-week-header-row">${_getWeekDates().map(d => {
    const count = dayCounts[_isoDate(d)] || 0;
    return `
      <div class="rb-week-header-day${count ? ' rb-week-header-has-shift' : ''}">
        <span class="rb-week-header-dow">${_WEEKDAY_SHORT[d.getDay()]}</span>
        <span class="rb-week-header-date">${_fmtDate(d)}</span>
        ${count ? `<span class="rb-week-header-count">${count} shift${count > 1 ? 's' : ''}</span>` : ''}
      </div>`;
  }).join('')}</div>`;

  if (!activeLocs.length) {
    grid.innerHTML = weekRow + `<div style="padding:2.5rem;text-align:center;color:#6b6b65;font-size:13px">No shifts on this rota yet.</div>`;
    return;
  }

  let html = weekRow;
  activeLocs.forEach(loc => {
    // Chronological order — also what makes "+ Add shift" land a new
    // column in the right place: the whole builder refetches and re-sorts
    // after every mutation, so insertion order takes care of itself.
    const shifts = [...(_rota[loc.id] || [])].sort((a, b) => a.startIso.localeCompare(b.startIso));

    let block = `<div class="rb-loc-block-header" style="background:${loc.color}2e">
      <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="${loc.color}" stroke-width="2"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>
      <span class="rb-loc-block-name" style="color:${loc.color}">${loc.name}</span>
      <span class="rb-loc-block-count">${shifts.length} shift${shifts.length > 1 ? 's' : ''}</span>
    </div>
    <div class="rb-shift-strip">`;

    shifts.forEach((s, idx) => {
      // Always numeric ("Shift 1", "Shift 2"...) — the real description can
      // be long free text and is intentionally never shown on the card.
      const name = _ordinalShiftName(idx);
      // Published-rota "cancel" (PATCH) is a status change, not a delete —
      // the record stays in the response, so it needs its own visual state
      // rather than just disappearing like a draft delete would.
      const cancelled = _isCancelled(s.shiftStatus);
      const staffRows = (s.staff || []).map(st => {
        const stId = _staffId(st);
        // A whole cancelled shift can't have anyone (un)assigned from it —
        // but a single person's assignment can also be cancelled on its own
        // (a separate action from cancelling the shift), so this strikes
        // through per-person, not just when the whole shift is cancelled.
        const staffCancelled = cancelled || _isStaffCancelled(st);
        const removeBtn = staffCancelled ? '' : `
          <button class="rb-shift-staff-remove" title="Remove from shift" onclick="event.stopPropagation(); window.rbRemoveStaff(${stId}, ${s.rotaShiftId})">
            <svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>`;
        return `<div class="rb-shift-staff-name${staffCancelled ? ' rb-shift-staff-cancelled' : ''}">
          <span>${_staffName(st)}</span>${removeBtn}
        </div>`;
      }).join('');
      const cancelledBadge = cancelled ? `<span class="rb-cancelled-badge">Cancelled</span>` : '';
      const delBtnHtml = cancelled
        ? ''
        : `<button class="rb-shift-col-del" title="Remove shift" onclick="event.stopPropagation(); window.rbDeleteShift(${s.rotaShiftId})">
            <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>`;
      const assignBtnHtml = cancelled
        ? `<button class="rb-assign-btn-v rb-assign-btn-disabled" disabled title="This shift is cancelled">
            <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
            Assign
          </button>`
        : `<button class="rb-assign-btn-v" onclick="event.stopPropagation(); window.rbOpenAssignPanel(${s.rotaShiftId}, '${loc.id}')">
            <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
            Assign
          </button>`;
      block += `<div class="rb-shift-col${cancelled ? ' rb-shift-col-cancelled' : ''}" onclick="window.rbOpenShiftDetail(${s.rotaShiftId}, '${loc.id}')" title="View shift details">
        <div class="rb-shift-col-header">
          <div class="rb-shift-col-times">
            ${_shiftHeaderHtml(name, s)}${cancelledBadge}
          </div>
          ${delBtnHtml}
        </div>
        <div class="rb-shift-col-body">
          ${staffRows}
          ${assignBtnHtml}
        </div>
      </div>`;
    });

    block += `<button class="rb-shift-col-add" onclick="window.rbOpenAddShift('${loc.id}')">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
        Add shift
      </button></div>`; // close .rb-shift-strip

    // Thick colored bar down the left edge (the block's main visual anchor)
    // plus a thin ring on the other three sides — via inset box-shadow so
    // it never eats into the block's own layout width.
    const outline = [
      `inset 6px 0 0 0 ${loc.color}`,
      `inset -1.5px 0 0 0 ${loc.color}70`,
      `inset 0 1.5px 0 0 ${loc.color}70`,
      `inset 0 -1.5px 0 0 ${loc.color}70`,
    ].join(',');
    html += `<div class="rb-loc-block" style="box-shadow:${outline}">${block}</div>`;
  });

  grid.innerHTML = html;
}

// ── STAFF GRID ────────────────────────────────────────────────────
// Mirrors the Weekly rota tab's layout: no day-of-week grid, one card per
// person containing a horizontally-scrolling strip of that person's shifts
// (ordered chronologically), each card reusing _shiftHeaderHtml so times/
// dates render identically — only the eyebrow label swaps to the venue name.
function _renderStaffGrid() {
  const grid = document.getElementById('rb-staff-grid');
  if (!grid) return;

  const scheduled = _allStaff.filter(s => _staffShifts(s.id).shifts > 0);

  if (!scheduled.length) {
    grid.innerHTML = `<div style="padding:2.5rem;text-align:center;color:#6b6b65;font-size:13px">No staff scheduled yet — assign staff from the <strong>Weekly rota</strong> tab.</div>`;
    return;
  }

  let html = '';
  scheduled.forEach(({ id: userId, name }) => {
    const { shifts, hours } = _staffShifts(userId);

    const items = [];
    _locations.forEach(loc => {
      (_rota[loc.id] || []).forEach(s => {
        if ((s.staff || []).some(st => _staffId(st) === userId)) items.push({ ...s, locName: loc.name, locColor: loc.color });
      });
    });
    items.sort((a, b) => a.startIso.localeCompare(b.startIso));

    let block = `<div class="rb-loc-block-header" style="background:#f5f5f3">
      <div class="rb-avatar" style="width:22px;height:22px;font-size:9px">${_initials(name)}</div>
      <span class="rb-loc-block-name" style="color:#1a1a18">${name}</span>
      <span class="rb-loc-block-count">${shifts} shift${shifts > 1 ? 's' : ''} · ${hours.toFixed(1)}h</span>
    </div>
    <div class="rb-shift-strip">`;

    items.forEach(s => {
      block += `<div class="rb-shift-col">
        <div class="rb-shift-col-header" style="border-bottom:none;margin-bottom:0;padding-bottom:0">
          <div class="rb-shift-col-times">
            ${_shiftHeaderHtml(s.locName, s)}
          </div>
        </div>
      </div>`;
    });

    block += `</div>`;
    html += `<div class="rb-loc-block" style="border:0.5px solid rgba(0,0,0,0.08)">${block}</div>`;
  });

  grid.innerHTML = html;
}

// ── TEMPLATES VIEW ────────────────────────────────────────────────
function _renderTemplates() {
  const el = document.getElementById('rb-templates-view');
  if (!el) return;
  let html = `<div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:12px;margin-bottom:1.5rem">`;
  _templates.forEach(t => {
    const h = _calcHours(t.start, t.end);
    html += `<div class="rb-tpl-card" style="background:#fff;border:0.5px solid rgba(0,0,0,0.08);border-top:3px solid ${t.color};border-radius:12px;padding:1rem;position:relative">
      <button class="rb-tpl-del" title="Delete template" onclick="window.rbDeleteTemplate('${t.id}', event)">
        <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>
      </button>
      <div style="display:flex;align-items:center;gap:8px;margin-bottom:10px">
        <span style="width:12px;height:12px;border-radius:50%;background:${t.color};display:block;flex-shrink:0"></span>
        <span style="font-size:14px;font-weight:600;color:#1a1a18">${t.name}</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:5px">
        <div style="font-size:12px;color:#6b6b65">🕐 ${t.start} – ${t.end}</div>
        <div style="font-size:12px;color:#6b6b65">⏳ ${h.toFixed(1)} hours</div>
      </div>
    </div>`;
  });
  html += `</div><button class="rb-btn rb-btn-primary" onclick="window.rbNewShift()">+ Create shift template</button>`;
  el.innerHTML = html;
}

window.rbDeleteTemplate = function(id, ev) {
  if (ev) ev.stopPropagation();
  const tpl = _templates.find(t => t.id === id);
  if (!tpl) return;

  let inUse = false;
  _locations.forEach(loc => DAYS.forEach((_, di) => {
    if ((_rota[loc.id]?.[di] || []).some(s => s.templateId === id)) inUse = true;
  }));

  showConfirm({
    title: 'Delete template?',
    message: `"${tpl.name}" (${tpl.start} – ${tpl.end}) will be removed from your templates.`,
    detail: inUse ? 'Shifts already placed with this template keep their times and staff.' : '',
    confirmLabel: 'Delete template',
    variant: 'danger',
    onConfirm: () => {
      _templates = _templates.filter(t => t.id !== id);
      _saveTemplates();
      _renderTemplates();
      _renderBuilderSidebar();
      _renderRotaGrid();
      if (window.showToast) window.showToast('Template deleted');
    },
  });
};

// ── SHIFT TEMPLATE BUILDER (assign panel in form mode) ───────────
// Dormant: its entry points (header/sidebar buttons, Templates tab) are
// commented out in rota.html — shift templates are no longer used anywhere.
// Left intact only in case they're reinstated later.
window.rbNewShift = function() {
  if (!_currentRota) return;
  window.rbClosePanel();

  const titleEl = document.getElementById('rb-panel-title');
  if (titleEl) titleEl.textContent = 'New shift template';

  const metaEl = document.getElementById('rb-panel-meta');
  if (metaEl) metaEl.innerHTML = '';

  const assignedEl = document.getElementById('rb-panel-assigned');
  if (assignedEl) assignedEl.style.display = 'none';

  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = 'none';

  const listEl = document.getElementById('rb-staff-list-scroll');
  if (listEl) {
    listEl.innerHTML = `
      <div style="padding:0 0 1rem">
        <div class="rb-field">
          <label>Template name</label>
          <input type="text" id="rb-tpl-name" placeholder="e.g. Late night" autocomplete="off">
        </div>
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px">
          <div class="rb-field"><label>Start time</label><input type="time" id="rb-tpl-start" value="22:00"></div>
          <div class="rb-field"><label>End time</label><input type="time" id="rb-tpl-end" value="04:00"></div>
        </div>
        <div id="rb-tpl-error" style="display:none;color:#c0392b;font-size:12px;margin-top:4px"></div>
      </div>`;
  }

  const footerEl = document.getElementById('rb-panel-footer');
  if (footerEl) {
    footerEl.innerHTML = `
      <button class="rb-btn rb-btn-primary" style="flex:1" onclick="window.rbSaveTemplate()">Save template</button>
      <button class="rb-btn" onclick="window.rbClosePanel()">Cancel</button>`;
  }

  const panel = document.getElementById('rb-assign-panel');
  if (panel) panel.classList.add('rb-panel-open');
};

window.rbSaveTemplate = function() {
  const name  = document.getElementById('rb-tpl-name')?.value.trim();
  const start = document.getElementById('rb-tpl-start')?.value;
  const end   = document.getElementById('rb-tpl-end')?.value;
  const errEl = document.getElementById('rb-tpl-error');
  const showErr = msg => { if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; } };

  if (!name)           { showErr('Please enter a template name.'); return; }
  if (!start || !end)  { showErr('Please set start and end times.'); return; }

  const id = name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') + '-' + Date.now().toString(36);
  const tpl = { id, name, start, end, color: TPL_COLORS[_templates.length % TPL_COLORS.length] };
  _templates.push(tpl);
  _saveTemplates();

  window.rbClosePanel();
  _renderBuilderSidebar();
  _renderRotaGrid();
  _renderSummary();
  const tplView = document.querySelector('.rb-view.rb-view-active');
  if (tplView?.id === 'rb-view-templates') _renderTemplates();
  if (window.showToast) window.showToast(`Template "${name}" saved ✓`);
};

function _escapeHtml(str) {
  if (!str) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function _escapeJsStr(str) {
  if (!str) return '';
  return String(str).replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/"/g, '\\"');
}

let _locSearchDebounceTimer = null;

window.rbOnLocationSearchInput = function(val) {
  const query = (val || '').trim();
  const resultsEl = document.getElementById('rb-shift-loc-results');
  if (!resultsEl) return;

  if (_locSearchDebounceTimer) clearTimeout(_locSearchDebounceTimer);

  if (query.length < 3) {
    resultsEl.style.display = 'block';
    resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:#71716b">Type at least 3 letters to search…</div>`;
    return;
  }

  resultsEl.style.display = 'block';
  resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:#71716b">Searching locations…</div>`;

  _locSearchDebounceTimer = setTimeout(async () => {
    try {
      const items = await searchLocations(query);
      if (!items || items.length === 0) {
        resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:#71716b">No locations found matching "${_escapeHtml(query)}"</div>`;
        return;
      }
      resultsEl.innerHTML = items.map(loc => {
        const name = loc.place_name || `Location ${loc.id}`;
        const sub = [loc.company, loc.address, loc.postcode].filter(Boolean).join(' · ');
        return `
          <div class="rb-loc-search-item" onclick="window.rbSelectShiftLocation('${loc.id}', '${_escapeJsStr(name)}')">
            <div style="font-weight:600;font-size:13.5px;color:#1a1a18">${_escapeHtml(name)}</div>
            ${sub ? `<div style="font-size:12px;color:#71716b;margin-top:2px">${_escapeHtml(sub)}</div>` : ''}
          </div>
        `;
      }).join('');
    } catch (e) {
      resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:#c0392b">Error searching locations</div>`;
    }
  }, 250);
};

window.rbSelectShiftLocation = function(id, name) {
  const locIdInput = document.getElementById('rb-shift-loc');
  const selectedBox = document.getElementById('rb-shift-loc-selected');
  const selectedName = document.getElementById('rb-shift-loc-selected-name');
  const searchWrap = document.getElementById('rb-shift-loc-search-wrap');
  const resultsEl = document.getElementById('rb-shift-loc-results');

  if (locIdInput) locIdInput.value = id;
  if (selectedName) selectedName.textContent = name;
  if (selectedBox) selectedBox.style.display = 'flex';
  if (searchWrap) searchWrap.style.display = 'none';
  if (resultsEl) resultsEl.style.display = 'none';
};

window.rbClearShiftLocation = function() {
  const locIdInput = document.getElementById('rb-shift-loc');
  const selectedBox = document.getElementById('rb-shift-loc-selected');
  const searchWrap = document.getElementById('rb-shift-loc-search-wrap');
  const searchInput = document.getElementById('rb-shift-loc-search');
  const resultsEl = document.getElementById('rb-shift-loc-results');

  if (locIdInput) locIdInput.value = '';
  if (selectedBox) selectedBox.style.display = 'none';
  if (searchWrap) searchWrap.style.display = 'block';
  if (searchInput) {
    searchInput.value = '';
    searchInput.focus();
  }
  if (resultsEl) {
    resultsEl.style.display = 'none';
    resultsEl.innerHTML = '';
  }
};

// ── ADD SHIFT (real — POST /rota/rotas/{id}/shifts) ───────────────
// Reused as both entry points: called with args from an existing row's
// header "Add shift" button (blank form) or a location's trailing
// "+ Add shift" card (pre-selects that venue). Either way everything stays
// editable before submit, within the current rota's own week.
window.rbOpenAddShift = function(locId) {
  if (!_currentRota) return;
  window.rbClosePanel();

  const titleEl = document.getElementById('rb-panel-title');
  if (titleEl) titleEl.textContent = 'Add shift';

  const metaEl = document.getElementById('rb-panel-meta');
  if (metaEl) metaEl.innerHTML = '';

  const assignedEl = document.getElementById('rb-panel-assigned');
  if (assignedEl) assignedEl.style.display = 'none';

  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = 'none';

  // A shift must start within the rota's own week, but its end may roll
  // into the day right after week_end (an overnight shift starting on the
  // rota's last day) — so the two fields get slightly different bounds.
  const minStart = `${_currentRota.weekStart}T00:00`;
  const maxStart = `${_currentRota.weekEnd}T23:59`;
  const minEnd   = minStart;
  const maxEnd   = `${_addDaysIso(_currentRota.weekEnd, 1)}T23:59`;

  const preselected = locId != null ? _locations.find(l => String(l.id) === String(locId)) : null;

  const listEl = document.getElementById('rb-staff-list-scroll');
  if (listEl) {
    listEl.innerHTML = `
      <div style="padding:0 0 1rem">
        <div class="rb-field">
          <label>Location <span style="color:#c0392b">*</span></label>
          <input type="hidden" id="rb-shift-loc" value="${preselected ? preselected.id : ''}">
          
          <div id="rb-shift-loc-selected" style="${preselected ? 'display:flex;' : 'display:none;'}margin-bottom:8px;padding:8px 12px;background:#f5f5f0;border:1px solid #e0e0d8;border-radius:6px;align-items:center;justify-content:space-between">
            <span style="font-weight:500;font-size:13.5px" id="rb-shift-loc-selected-name">${preselected ? _escapeHtml(preselected.name) : ''}</span>
            <button type="button" onclick="window.rbClearShiftLocation()" style="background:none;border:none;color:#888;cursor:pointer;font-size:16px;line-height:1;padding:0 4px" title="Change location">&times;</button>
          </div>

          <div id="rb-shift-loc-search-wrap" style="${preselected ? 'display:none;' : ''}position:relative">
            <input type="text" id="rb-shift-loc-search" placeholder="Type at least 3 letters to search location…" autocomplete="off" oninput="window.rbOnLocationSearchInput(this.value)">
            <div id="rb-shift-loc-results" class="rb-loc-search-results" style="display:none"></div>
          </div>
        </div>
        <div class="rb-field">
          <label>Start date &amp; time</label>
          <input type="datetime-local" id="rb-shift-start" min="${minStart}" max="${maxStart}">
        </div>
        <div class="rb-field">
          <label>End date &amp; time</label>
          <input type="datetime-local" id="rb-shift-end" min="${minEnd}" max="${maxEnd}">
        </div>
        <div class="rb-field">
          <label>Description <span style="color:#c0392b">*</span></label>
          <textarea id="rb-shift-desc" class="rb-shift-desc-area" rows="5" maxlength="2000"
            placeholder="e.g. Late night door security 🌙 — check ID at entrance, radio check every hour..."></textarea>
        </div>
        <div id="rb-shift-error" style="display:none;color:#c0392b;font-size:12px;margin-top:4px"></div>
      </div>`;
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

window.rbFillShiftTimesFromTemplate = function() {
  const tplId = document.getElementById('rb-shift-tpl')?.value;
  const tpl   = _templates.find(t => t.id === tplId);
  if (!tpl) return;
  const startEl = document.getElementById('rb-shift-start');
  const endEl   = document.getElementById('rb-shift-end');
  const descEl  = document.getElementById('rb-shift-desc');
  if (startEl) startEl.value = tpl.start;
  if (endEl)   endEl.value   = tpl.end;
  if (descEl && !descEl.value.trim()) descEl.value = tpl.name;
};

window.rbSubmitAddShift = async function() {
  if (!_currentRota) return;
  const locId    = document.getElementById('rb-shift-loc')?.value;
  const startDT  = document.getElementById('rb-shift-start')?.value; // 'YYYY-MM-DDTHH:MM'
  const endDT    = document.getElementById('rb-shift-end')?.value;
  const desc     = document.getElementById('rb-shift-desc')?.value.trim();
  const errEl    = document.getElementById('rb-shift-error');
  const showErr  = msg => { if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; } };

  if (!locId)  { showErr('Please select a location.'); return; }
  if (!startDT) { showErr('Please set a start date and time.'); return; }
  if (!endDT)   { showErr('Please set an end date and time.'); return; }
  if (endDT <= startDT) { showErr('End date & time must be after the start.'); return; }
  if (!desc)   { showErr('Please enter a description.'); return; }

  const [startDate, startTime] = startDT.split('T');
  const [endDate, endTime]     = endDT.split('T');

  // A shift can only start inside this rota's own week; its end may roll
  // one day past week_end (an overnight shift starting on the last day).
  if (startDate < _currentRota.weekStart || startDate > _currentRota.weekEnd) {
    showErr(`Start date must fall within this rota's week (${_fmtDayDate(new Date(_currentRota.weekStart + 'T00:00:00'))} – ${_fmtDayDate(new Date(_currentRota.weekEnd + 'T00:00:00'))}).`);
    return;
  }
  if (endDate < _currentRota.weekStart || endDate > _addDaysIso(_currentRota.weekEnd, 1)) {
    showErr(`End date is too far outside this rota's week (${_fmtDayDate(new Date(_currentRota.weekStart + 'T00:00:00'))} – ${_fmtDayDate(new Date(_currentRota.weekEnd + 'T00:00:00'))}).`);
    return;
  }
  const startDateObj = startDT ? parseUKDate(startDT) : null;
  const endDateObj   = endDT ? parseUKDate(endDT) : null;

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
    const newId   = created?.rota_shift_id ?? created?.id;
    _rememberShiftDesc(newId, desc);
    window.rbClosePanel();
    if (window.showToast) window.showToast('Shift added ✓');
    await window.rotaOpenBuilder(_currentRota.id); // refetch from server truth, re-render
  } catch (e) {
    showErr(e.message || 'Failed to add shift. Please try again.');
    if (btn) { btn.textContent = 'Add shift'; btn.disabled = false; }
  }
};

// ── DELETE SHIFT (real — DELETE /rota/rota-shifts/{id}) ────────────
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
        await window.rotaOpenBuilder(_currentRota.id); // refetch from server truth, re-render
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${published ? 'cancel' : 'remove'} shift — ` + (e.message || ''));
      }
    },
  });
};

// ── PUBLISH (real — POST /rota/{id}/publish) ────────────────────────
// Publishing does NOT lock the rota — shifts and staff assignment stay
// editable after publish (see _isPublished/_applyReadOnlyState), and any
// change made post-publish takes effect for staff immediately. This guard
// just avoids re-publishing an already-published rota.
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
        await window.rotaOpenBuilder(_currentRota.id); // refetch from server truth, re-render
      } catch (e) {
        if (window.showToast) window.showToast('Failed to publish — ' + (e.message || ''));
      }
    },
  });
};

// ── ASSIGN STAFF PANEL (real — POST/DELETE /rota/rota-shifts/{id}/staff) ──
// _activeCell now identifies a real shift ({ rotaShiftId, locId }) instead
// of the old day/template-keyed cell from before the shift-strip redesign.
function _activeShift() {
  if (!_activeCell) return null;
  return (_rota[_activeCell.locId] || []).find(s => s.rotaShiftId === _activeCell.rotaShiftId) || null;
}

window.rbOpenAssignPanel = async function(rotaShiftId, locId) {
  if (!_currentRota) return;
  window.rbClosePanel();

  _activeCell = { rotaShiftId: Number(rotaShiftId), locId };
  _pendingAssignIds = new Set();
  const shift = _activeShift();
  if (!shift) return;

  const loc = _locations.find(l => String(l.id) === String(locId));
  const shiftsAtLoc = [...(_rota[locId] || [])].sort((a, b) => a.startIso.localeCompare(b.startIso));
  const idx = shiftsAtLoc.findIndex(s => s.rotaShiftId === shift.rotaShiftId);

  const titleEl = document.getElementById('rb-panel-title');
  if (titleEl) titleEl.textContent = 'Assign staff';

  const metaEl = document.getElementById('rb-panel-meta');
  if (metaEl) {
    metaEl.innerHTML = `
      <span class="rb-meta-tag">${loc ? loc.name : 'Location'}</span>
      <span class="rb-meta-tag">${idx >= 0 ? _ordinalShiftName(idx) : ''}</span>
      <span class="rb-meta-tag">${_fmt12h(shift.start)} → ${_fmt12h(shift.end)}</span>`;
  }

  const searchWrap = document.querySelector('.rb-panel-search-wrap');
  if (searchWrap) searchWrap.style.display = '';

  // Pick multiple names from the list below, then submit them all at once —
  // one POST per selected user_id (see rbSubmitAssignStaff).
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

  // The staff roster loads once in the background when the rota page first
  // opens (see renderRotaPage), so it's normally ready already — but if the
  // admin opens Assign before that resolves (or it failed), wait for it
  // here instead of showing a false "No staff found" for an empty list.
  if (!_allStaff.length) {
    const listEl = document.getElementById('rb-staff-list-scroll');
    if (listEl) listEl.innerHTML = `<div style="padding:2rem;text-align:center;color:#a0a099;font-size:13px">Loading staff…</div>`;
    try {
      await (_staffLoadPromise || _loadStaff());
    } catch (e) {
      if (_activeCell?.rotaShiftId === Number(rotaShiftId) && listEl) {
        listEl.innerHTML = `<div style="padding:2rem;text-align:center;color:var(--red);font-size:13px">Failed to load staff — ${e.message}</div>`;
      }
      return;
    }
    // Bail if the admin closed the panel or switched shifts while waiting.
    if (_activeCell?.rotaShiftId !== Number(rotaShiftId) || _activeCell?.locId !== locId) return;
  }

  _renderStaffList('');
};

window.rbClosePanel = function() {
  const panel = document.getElementById('rb-assign-panel');
  if (panel) panel.classList.remove('rb-panel-open');
  _activeCell = null;
  _pendingAssignIds = new Set();
  // Restore the search bar in case the panel was in template-form mode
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
        <span style="flex:1;font-size:13px;color:#1a1a18">${name}</span>
        <button class="rb-btn rb-btn-ghost rb-btn-sm" onclick="window.rbRemoveStaff(${id})">Remove</button>
      </div>`;
    }).join('')}`;
}

// Only lists staff NOT already on this shift — the already-assigned ones
// have their own section above (_renderAssigned) with individual Remove
// buttons. Rows here are a multi-select (checkbox-like) picker, not an
// immediate-action button: clicking toggles membership in
// _pendingAssignIds only, so an admin can tick several names, then submit
// them all in one batch via rbSubmitAssignStaff.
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
    el.innerHTML = `<div style="padding:2rem;text-align:center;color:#a0a099;font-size:13px">${msg}</div>`;
    _updateAssignSubmitBtn();
    return;
  }

  el.innerHTML = filtered.map(s => {
    const isSelected = _pendingAssignIds.has(s.id);
    const { shifts, hours } = _staffShifts(s.id);
    return `
      <div class="rb-staff-item${isSelected ? ' rb-is-assigned' : ''}" onclick="window.rbToggleStaff(${s.id})" title="${s.name}">
        <div class="rb-avatar">${_initials(s.name)}</div>
        <div class="rb-staff-info">
          <div class="rb-staff-name">${s.name}</div>
          <div class="rb-staff-sub">${shifts ? `${shifts} shift${shifts>1?'s':''} · ${hours.toFixed(0)}h this week` : 'Not yet scheduled'}</div>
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
  btn.disabled = n === 0;
  btn.textContent = n ? `Assign ${n} staff` : 'Assign staff';
}

// Purely local — just moves a name in/out of the pending selection. No
// network call happens until rbSubmitAssignStaff is pressed.
window.rbToggleStaff = function(userId) {
  if (!_activeCell) return;
  if (_pendingAssignIds.has(userId)) _pendingAssignIds.delete(userId);
  else _pendingAssignIds.add(userId);
  _renderStaffList(document.getElementById('rb-staff-search')?.value || '');
};

// Submits every selected staff member as one POST /rota/rota-shifts/{id}/staff
// call each (looped — the backend endpoint assigns one user_id at a time),
// then refreshes once from server truth.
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
    if (failedCount === 0)      window.showToast(`${okCount} staff assigned ✓`);
    else if (okCount === 0)     window.showToast(`Failed to assign ${failedCount} staff`);
    else                        window.showToast(`${okCount} assigned, ${failedCount} failed`);
  }

  await _refreshBuilderKeepPanel();
};

// Removing an assignment requires confirmation — unlike adding, it's a
// destructive action for whoever was relying on that shift. Callable two
// ways: from the Assign panel (rotaShiftId omitted, falls back to the panel's
// _activeCell) or directly from a × on a grid card's staff name (explicit
// rotaShiftId, works whether or not the panel is even open).
window.rbRemoveStaff = function(userId, rotaShiftId) {
  if (!_currentRota) return;
  rotaShiftId = rotaShiftId ?? _activeCell?.rotaShiftId;
  if (rotaShiftId == null) return;

  let shift = null;
  for (const shifts of Object.values(_rota)) {
    const found = (shifts || []).find(s => s.rotaShiftId === rotaShiftId);
    if (found) { shift = found; break; }
  }

  const staffEntry   = (shift?.staff || []).find(st => _staffId(st) === userId);
  const staffMember  = _allStaff.find(s => s.id === userId);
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

// ── SHIFT DETAIL MODAL (opened by clicking a grid card) ──────────────
// Shows/edits one shift's own fields (time, description — editing is
// UI-only for now, no save endpoint yet) and fully manages its staff
// (assign/remove — those endpoints already exist, so this part is live).
// Deliberately separate state/functions from the slide-in Assign panel
// above (_activeCell/_pendingAssignIds) — the "Assign" button on a card
// still opens that panel independently; this modal is a second, newer
// entry point reached by clicking the card itself.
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

  // Same color this location gets everywhere else in the builder (grid
  // block outline, sidebar swatch) — makes it instantly obvious which venue
  // this shift belongs to without reading the name.
  const badgeEl = document.getElementById('sd-loc-badge');
  const nameEl  = document.getElementById('sd-loc-name');
  if (nameEl) nameEl.textContent = loc ? loc.name : 'Location';
  if (badgeEl) {
    const color = loc?.color || 'var(--g)';
    badgeEl.style.color = color;
    badgeEl.style.background = loc ? `${loc.color}22` : 'var(--g5)';
    badgeEl.style.border = `1px solid ${loc ? loc.color + '55' : 'var(--g4)'}`;
  }

  const startEl = document.getElementById('sd-start');
  const endEl   = document.getElementById('sd-end');
  if (startEl) startEl.value = `${_isoToDateStr(shift.startIso)}T${shift.start}`;
  if (endEl)   endEl.value   = `${_isoToDateStr(shift.endIso)}T${shift.end}`;

  const descEl = document.getElementById('sd-desc');
  if (descEl) descEl.value = shift.description || '';

  // This whole modal is view-only while the rota is a draft — no input
  // fields at all, just the plain values as text — and becomes the real
  // editable form once published. The grid/slide-in Assign panel are a
  // separate surface and stay fully editable regardless of status; this
  // toggle is scoped to the Shift Detail modal only. A cancelled shift is
  // never editable either, even if the rota itself is published — it's
  // terminal, matching the grid's own disabled Delete/Assign on a cancelled
  // shift, which this modal never checked before.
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
    if (listEl) listEl.innerHTML = `<div style="padding:1rem;text-align:center;color:#a0a099;font-size:13px">Loading staff…</div>`;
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

// Real — PUT /rota/published/rota-shifts/{id}, updates description, start, and end.
// Only callable once the rota is published, matching the field-locking in rbOpenShiftDetail.
window.rbSaveShiftDetail = async function() {
  if (!_isPublished()) {
    if (window.showToast) window.showToast('This rota is still a draft — publish it first to edit shift details.');
    return;
  }
  if (_detailRotaShiftId == null) return;

  const descEl  = document.getElementById('sd-desc');
  const startEl = document.getElementById('sd-start');
  const endEl   = document.getElementById('sd-end');

  const desc     = descEl?.value.trim() || '';
  const startVal = startEl?.value;
  const endVal   = endEl?.value;

  const startDate = startVal ? parseUKDate(startVal) : null;
  const endDate   = endVal ? parseUKDate(endVal) : null;

  const startIso = startDate ? startDate.toISOString() : undefined;
  const endIso   = endDate ? endDate.toISOString() : undefined;

  const btn = document.getElementById('sd-save-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Saving…'; }

  try {
    await editRotaShiftPublished(_detailRotaShiftId, { description: desc, start: startIso, end: endIso });
    _rememberShiftDesc(_detailRotaShiftId, desc); // keep the local cache in sync too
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
  const assigned   = shift?.staff || [];
  const cancelled  = _isCancelled(shift?.shiftStatus);
  // Staff management inside this modal is locked on drafts — the assigned
  // list is still shown (view-only, per the "display all shift details" ask)
  // but remove buttons only render once published.
  const canManage  = _isPublished() && !cancelled;
  if (!assigned.length) {
    el.innerHTML = `<div style="font-size:12px;color:#a0a099">No one assigned yet</div>`;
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
        <span>${name}</span>${removeBtn}
      </div>`;
  }).join('');
}

function _renderDetailStaffList(filter) {
  const shift       = _detailShift();
  const assignedIds = new Set((shift?.staff || []).map(_staffId));
  const filtered    = _allStaff.filter(s => !assignedIds.has(s.id) && s.name.toLowerCase().includes(filter.toLowerCase()));
  const el          = document.getElementById('sd-staff-list');
  if (!el) return;

  // #sd-staff-manage (this list's own container) is hidden entirely on
  // drafts by rbOpenShiftDetail, so there's nothing to render here in that
  // case — this only actually runs once published.
  if (!_isPublished()) return;

  if (!filtered.length) {
    const msg = _allStaff.length && _allStaff.every(s => assignedIds.has(s.id))
      ? 'Everyone is already assigned to this shift'
      : 'No staff found';
    el.innerHTML = `<div style="padding:1rem;text-align:center;color:#a0a099;font-size:13px">${msg}</div>`;
    _updateDetailAssignBtn();
    return;
  }

  el.innerHTML = filtered.map(s => {
    const isSelected = _detailPendingIds.has(s.id);
    return `
      <div class="rb-staff-item${isSelected ? ' rb-is-assigned' : ''}" onclick="window.rbDetailToggleStaff(${s.id})" title="${s.name}">
        <div class="rb-avatar">${_initials(s.name)}</div>
        <div class="rb-staff-info"><div class="rb-staff-name">${s.name}</div></div>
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
  const rotaShiftId  = _detailRotaShiftId;
  const staffEntry   = (_detailShift()?.staff || []).find(st => _staffId(st) === userId);
  const staffMember  = _allStaff.find(s => s.id === userId);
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

// Refetches the open rota (so the grid behind the modal stays in sync too)
// and re-renders just the modal's assigned/staff-list sections in place.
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

// ── EXPORT TO EXCEL ──────────────────────────────────────────────────
// Matches the shape of the company's existing "MS ROTA" workbook: a "Rota"
// sheet (venue → day-of-week → staff Name/Start/Finish/Total, venue block
// colored/merged down its rows) plus a "Payroll" sheet limited to the HR
// fields this app actually has (NI, UTR, Badge, Right to work) — the
// original's pay-rate/tax/pension columns aren't in our data model at all
// and are deliberately left out rather than faked with blanks. Cancelled
// shifts and cancelled staff assignments are excluded. Published rotas only.
//
// Uses ExcelJS, not SheetJS (window.XLSX, used elsewhere e.g. the Staff
// page) — SheetJS's free/community build cannot write any cell styling
// (bold, fills, borders) at all, that's locked behind their paid Pro tier.
// ExcelJS is free and has a full styling API, needed for the colors/bold
// headers/day demarcation this export wants.
const XL_DAY_NAMES = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
const XL_BLOCK_COLS = 5; // Name, Start, Finish, Total, spacer — per day
const XL_HEADER_FILL    = 'FF004F4F'; // app's teal
const XL_SUBHEADER_FILL = 'FFE0F2F2'; // app's --g3 tint
const XL_SUBHEADER_TEXT = 'FF004F4F';
const XL_ALT_ROW_FILL   = 'FFF7F7F5';
const XL_THIN_BORDER    = { style: 'thin', color: { argb: 'FFD8D8D8' } };
const XL_DAY_BORDER     = { style: 'medium', color: { argb: 'FF004F4F' } }; // thick line between day blocks

function _excelTimeFraction(hhmm) {
  if (!hhmm) return null;
  const [h, m] = hhmm.split(':').map(Number);
  return (h * 60 + m) / (24 * 60);
}

// '#185FA5' -> 'FF185FA5' (ExcelJS ARGB — opaque alpha + the hex the app
// already uses everywhere else for this same location's color).
function _argb(hex) {
  if (!hex) return 'FF999999';
  return 'FF' + hex.replace('#', '').toUpperCase();
}

// One row per (location, weekday, staff) — the raw material for both the
// per-venue grouping below and the payroll staff list.
function _collectExportRows() {
  const rows = [];
  _locations.forEach(loc => {
    (_rota[loc.id] || []).forEach(s => {
      if (_isCancelled(s.shiftStatus)) return;
      const dayIdx = new Date(_isoToDateStr(s.startIso) + 'T00:00:00').getDay(); // 0=Sun..6=Sat
      const mondayIdx = dayIdx === 0 ? 6 : dayIdx - 1; // shift to 0=Mon..6=Sun
      (s.staff || []).forEach(st => {
        rows.push({
          locName: loc.name,
          locColor: loc.color,
          dayIdx: mondayIdx,
          userId: _staffId(st),
          name: _staffName(st),
          start: s.start,
          end: s.end,
          hours: _calcHours(s.start, s.end),
        });
      });
    });
  });
  return rows;
}

function _buildRotaSheet(wb, rows) {
  const ws = wb.addWorksheet('Rota');

  // Group by location, then by weekday, preserving chronological order
  // within a day (matches shift order elsewhere in the builder).
  const byLoc = new Map();
  rows.forEach(r => {
    if (!byLoc.has(r.locName)) byLoc.set(r.locName, { color: r.locColor, days: Array.from({ length: 7 }, () => []) });
    byLoc.get(r.locName).days[r.dayIdx].push(r);
  });

  ws.getColumn(1).width = 22;
  for (let d = 0; d < 7; d++) {
    const base = 2 + d * XL_BLOCK_COLS; // ExcelJS is 1-indexed; col 1 = venue
    ws.getColumn(base).width = 22;
    ws.getColumn(base + 1).width = 9;
    ws.getColumn(base + 2).width = 9;
    ws.getColumn(base + 3).width = 8;
    ws.getColumn(base + 4).width = 2; // spacer between day blocks
  }

  // Row 1 — day-of-week headers, bold white-on-teal, merged 4-wide, with a
  // thick left border marking a clear line between one day and the next.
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

  // Row 2 — Name/Start/Finish/Total sub-headers, bold teal-on-tint.
  const subRow = ws.getRow(2);
  subRow.height = 18;
  const venueHeaderCell = ws.getCell(2, 1);
  venueHeaderCell.value = 'Venue';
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

  // Data rows — one venue block at a time, colored with that venue's own
  // color (same hex used for it everywhere else in the builder), with
  // light alternating row shading and a thick left border repeating the
  // day-to-day demarcation from the header rows.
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
    venueCell.font = { bold: true, color: { argb: 'FFFFFFFF' } };
    venueCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: _argb(info.color) } };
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
    const wc = _currentRota.weekStart.split('-').reverse().join('_'); // DD_MM_YYYY
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `Rota wc${wc}.xlsx`;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);

    if (window.showToast) window.showToast('Rota exported ✓');
  } catch (e) {
    if (window.showToast) window.showToast('Export failed — ' + (e.message || ''));
  } finally {
    if (btn) { btn.disabled = false; btn.textContent = 'Export'; }
  }
};
