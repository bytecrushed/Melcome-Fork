import { openModal, closeModal, parseUKDate, pill } from '../utils.js';
import { createCompanyNormaliser } from '../normalise.js';
import { showConfirm } from '../ui.js';
import { API_BASE } from '../config.js';
import { getSession } from '../auth.js';
import { fetchLocations, editLocation } from '../api/locations-api.js';
import { fetchAllStaff, fetchUserById } from '../api/staff-api.js';
import { normaliseFullProfile } from '../staff/staff-detail.js';
import {
  fetchRotasByMonth, createRota, fetchRotaDetail, deleteRota, createRotaShift, deleteRotaShift,
  assignStaffToRotaShift, unassignStaffFromRotaShift, publishRota, unpublishRota,
  createRotaShiftPublished, cancelRotaShiftPublished, editRotaShift, editRotaShiftPublished,
  assignStaffToRotaShiftPublished, cancelStaffFromRotaShiftPublished,
} from '../api/rota-api.js';
import {
  fetchShiftsByDate, fetchAssignmentsByDate, createShift, editShift, cancelShift,
  assignStaff, unassignStaff, clockInJSON, clockOutJSON, setAdminAttendance,
} from '../api/shifts-api.js';

/* ══════════════════════════════════════════════════════════════════
   UNIFIED ROTA & SCHEDULE PAGE
   - Full-width 7-day column view (Mon–Sun) grouped by canonical sub-company
   - Sub-company sections are collapsible dropdowns, collapsed by default
   - Merges weekly Rota shifts + standalone One-off shifts + live Assignments
     & Clock-in/out attendance via published_shift_id
   - No sidebar, no Staff View tab, no job color coding or legend key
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
let _locations         = [];   // [{ id, name, rawCompany, company, address, postcode, latitude, longitude, picture, synthetic? }]
let _companyNormaliser = createCompanyNormaliser([], 'Other');
let _allStaff          = [];   // [{ id, name }]
let _staffLoadPromise  = null;

let _monthOffset       = 0;
let _weekStartIso      = '';   // Monday YYYY-MM-DD currently on screen
let _apiRotas          = [];
let _listReqGen        = 0;
let _builderRequestGen = 0;

let _currentRota       = null; // { id, name, status, weekStart, weekEnd } | null (one-off-only week)
let _rotaDetailCache   = null; // raw detail from GET /rota/rotas/{id}
let _rota              = {};   // { [locId]: [...unifiedShift] }
let _liveWeekShifts    = [];   // raw live shifts for the 7 visible dates
let _liveAssignmentsByShift = new Map(); // shift_id -> Array<normalisedAssignment>

let _activeLocFilter   = 'ALL';
let _activeStatusFilter = 'ALL';
let _rotaSearchQ       = '';
const _collapsedCompanies = new Map(); // company -> boolean (absent = collapsed by default)

let _activeCell        = null; // { uid, locId }
let _pendingAssignIds  = new Set();
let _addShiftMode      = 'rota'; // 'rota' | 'oneoff'

let _detailUid         = null;
let _detailLocId       = null;
let _detailPendingIds  = new Set();

const _locallyRemovedStaff = new Map();

function _markStaffLocallyRemoved(key, userId) {
  if (!_locallyRemovedStaff.has(key)) _locallyRemovedStaff.set(key, new Set());
  _locallyRemovedStaff.get(key).add(Number(userId));
}

function _clearStaffLocallyRemoved(key, userId) {
  _locallyRemovedStaff.get(key)?.delete(Number(userId));
}

// ── ESCAPE & DATE / FORMAT HELPERS ────────────────────────────────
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

function _activeWeekBounds() {
  const weekStart = _currentRota?.weekStart || _weekStartIso || _isoDate(_mondayOf(new Date()));
  const weekEnd   = _currentRota?.weekEnd   || _addDaysIso(weekStart, 6);
  return { weekStart, weekEnd };
}

function _getWeekDates() {
  const { weekStart } = _activeWeekBounds();
  const mon = new Date(weekStart + 'T00:00:00');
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

function _fmt24h(hhmm) {
  if (!hhmm) return '';
  const [h, m] = hhmm.split(':').map(Number);
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
}

function _fmtClockIso(iso) {
  if (!iso) return '—';
  const d = parseUKDate(iso);
  if (!d) return '—';
  return d.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', hour12: false, timeZone: 'Europe/London' });
}

function _getWeekLabel() {
  const dates = _getWeekDates();
  return `w/c ${dates[0].getDate()} ${MONTHS[dates[0].getMonth()]} ${dates[0].getFullYear()}`;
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

// ── LIVE STATUS DERIVATION (MATCHING SCHEDULE / ASSIGNMENTS) ──────
function _deriveStaffStatus(st, shift) {
  if (_isCancelled(shift.shiftStatus) || _isStaffCancelled(st)) return 'Cancelled';
  const rawSt = String(st.status || st.assignment_status || '').trim().toLowerCase();
  if (rawSt === 'declined') return 'Declined';

  const hasIn  = !!st.clockIn;
  const hasOut = !!st.clockOut;
  const endDt  = shift.endIso ? parseUKDate(shift.endIso) : null;
  const isPast = !!(endDt && endDt < new Date());

  if (hasIn && hasOut)  return 'Completed';
  if (hasIn && !hasOut) return isPast ? 'Missed clock out' : 'Ongoing';
  if (shift.liveShiftId && !hasIn && isPast) return 'No show';
  if (rawSt === 'accepted') return 'Accepted';
  return shift.liveShiftId ? 'Scheduled' : 'Draft';
}

function _staffDotClass(derived) {
  switch (derived) {
    case 'Completed':
    case 'Ongoing':          return 'rb-dot-green';
    case 'Missed clock out': return 'rb-dot-amber';
    case 'No show':
    case 'Declined':
    case 'Cancelled':        return 'rb-dot-red';
    case 'Accepted':         return 'rb-dot-blue';
    default:                 return 'rb-dot-gray';
  }
}

/* Staff name chip colour on weekly rota:
   - rejected / declined -> red (no strikethrough)
   - before publish (no liveShiftId) -> white
   - accepted / clocked in -> green
   - after publish, not yet accepted -> yellow */
function _staffChipClass(st, shift) {
  const rawSt = String(st?.status || st?.assignment_status || '').trim().toLowerCase();
  if (rawSt === 'declined' || rawSt === 'rejected') return 'rb-staff-rejected';
  if (!shift?.liveShiftId) return 'rb-staff-draft';
  if (rawSt === 'accepted' || st?.clockIn || st?.clockOut) return 'rb-staff-accepted';
  return 'rb-staff-pending';
}

function _deriveShiftStatus(shift) {
  if (_isCancelled(shift.shiftStatus)) return 'cancelled';
  const now     = new Date();
  const startDt = shift.startIso ? parseUKDate(shift.startIso) : null;
  const endDt   = shift.endIso   ? parseUKDate(shift.endIso)   : null;
  const anyOngoing = (shift.staff || []).some(st => _deriveStaffStatus(st, shift) === 'Ongoing');
  if (anyOngoing || (startDt && endDt && startDt <= now && now <= endDt)) return 'ongoing';
  if (endDt && endDt < now) return 'completed';
  return 'upcoming';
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
    latitude:   l.latitude ?? null,
    longitude:  l.longitude ?? null,
    color:      l.color || null,
    picture:    l.picture || null,
    synthetic:  false,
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

function _normaliseLiveAssignment(a) {
  const apiUser  = a.user  || {};
  const apiShift = a.shift || {};
  const att = a.attendance || null;
  const clockIn  = a.clock_in_time  ?? att?.clock_in_time  ?? null;
  const clockOut = a.clock_out_time ?? att?.clock_out_time ?? null;
  const fn = (a.first_name ?? apiUser.first_name ?? '').trim();
  const ln = (a.last_name  ?? apiUser.last_name  ?? '').trim();
  const name = (a.full_name ?? apiUser.full_name ?? [fn, ln].filter(Boolean).join(' '))?.trim() || null;

  return {
    assignmentId: a.id ?? a.assignment_id ?? null,
    shiftId:      Number(a.shift_id ?? apiShift.id ?? 0) || null,
    userId:       Number(a.user_id ?? apiUser.id ?? 0) || null,
    name:         name || a.staff_id || `Staff ${a.user_id ?? ''}`.trim(),
    status:       a.shift_assignment_status ?? a.status ?? att?.status ?? 'pending',
    clockIn,
    clockOut,
    latitude:     a.latitude ?? apiShift.latitude ?? null,
    longitude:    a.longitude ?? apiShift.longitude ?? null,
  };
}

async function _loadLiveWeekData(weekStartIso) {
  const dates = DAYS.map((_, i) => _addDaysIso(weekStartIso, i));

  const [shiftPages, assignPages] = await Promise.all([
    Promise.all(dates.map(d =>
      fetchShiftsByDate(d, 1, 100)
        .then(res => (Array.isArray(res) ? res : (res?.results ?? res?.items ?? res?.data ?? [])))
        .catch(() => [])
    )),
    Promise.all(dates.map(d =>
      fetchAssignmentsByDate(d, 1, 100)
        .then(res => (Array.isArray(res) ? res : (res?.results ?? res?.items ?? res?.assignments ?? res?.data ?? [])))
        .catch(() => [])
    )),
  ]);

  /* Deduplicate live shifts by id */
  const shiftMap = new Map();
  shiftPages.flat().forEach(s => {
    if (s?.id != null && !shiftMap.has(Number(s.id))) shiftMap.set(Number(s.id), s);
  });
  _liveWeekShifts = [...shiftMap.values()];

  /* Index assignments by shift_id (deduped by assignmentId or userId) */
  _liveAssignmentsByShift = new Map();
  assignPages.flat().forEach(raw => {
    const norm = _normaliseLiveAssignment(raw);
    if (!norm.shiftId) return;
    if (!_liveAssignmentsByShift.has(norm.shiftId)) _liveAssignmentsByShift.set(norm.shiftId, []);
    const list = _liveAssignmentsByShift.get(norm.shiftId);
    const exists = list.some(x =>
      (norm.assignmentId && x.assignmentId === norm.assignmentId) ||
      (norm.userId && x.userId === norm.userId)
    );
    if (!exists) list.push(norm);
  });
}

// ── LOCATION MATCHING & UNIFIED GRID BUILDER ──────────────────────
function _findOrCreateLocationForLiveShift(s) {
  const placeName = (s.place_name || '').trim();
  const rawComp   = (s.company || '').trim();
  const nameLow   = placeName.toLowerCase();

  let match = _locations.find(l => l.name.toLowerCase() === nameLow);
  if (!match && placeName) {
    const synId = `live-loc-${nameLow.replace(/[^a-z0-9]+/g, '-')}-${rawComp.toLowerCase().replace(/[^a-z0-9]+/g, '-')}`;
    match = _locations.find(l => l.id === synId);
    if (!match) {
      match = {
        id:         synId,
        name:       placeName || `Shift #${s.id}`,
        rawCompany: rawComp,
        company:    'Other',
        address:    s.address || '',
        postcode:   s.postcode || '',
        latitude:   s.latitude ?? null,
        longitude:  s.longitude ?? null,
        picture:    s.picture || null,
        synthetic:  true,
      };
      _locations.push(match);
    }
  }
  return match;
}

function _buildUnifiedGrid(detail) {
  const grid = {};
  _locations.forEach(loc => { grid[loc.id] = []; });
  const descCache = _loadShiftDescs();
  let locsChanged = false;
  const linkedPublishedIds = new Set();

  /* 1. Add all Rota shifts (if a Rota exists for this week) */
  (detail?.locations || []).forEach(entry => {
    const loc = entry.location;
    if (!loc?.id) return;
    if (!grid[loc.id]) grid[loc.id] = [];

    let locObj = _locations.find(l => String(l.id) === String(loc.id));
    if (!locObj) {
      locObj = {
        id:         loc.id,
        name:       loc.place_name || `Location ${loc.id}`,
        rawCompany: (loc.company || '').trim(),
        company:    'Other',
        address:    loc.address || '',
        postcode:   loc.postcode || '',
        latitude:   loc.latitude ?? null,
        longitude:  loc.longitude ?? null,
        color:      loc.color || null,
        picture:    loc.picture || null,
        synthetic:  false,
      };
      _locations.push(locObj);
      locsChanged = true;
    } else {
      if (!locObj.rawCompany && loc.company) {
        locObj.rawCompany = (loc.company || '').trim();
        locsChanged = true;
      }
      if (!locObj.color && loc.color) locObj.color = loc.color;
    }

    if (_isCancelled(entry.status)) return;
    const pubId = entry.published_shift_id ? Number(entry.published_shift_id) : null;
    if (pubId) linkedPublishedIds.add(pubId);
    const liveShiftObj = pubId ? _liveWeekShifts.find(s => Number(s.id) === pubId) : null;
    if (liveShiftObj && _isCancelled(liveShiftObj.status)) return;

    const liveAssigs = pubId ? (_liveAssignmentsByShift.get(pubId) || []) : [];
    const liveByUser = new Map(liveAssigs.filter(a => a.userId).map(a => [a.userId, a]));

    const uid = `rota:${entry.rota_shift_id}`;
    const removedIds = _locallyRemovedStaff.get(uid);
    const rawStaff = Array.isArray(entry.staff) ? entry.staff : [];
    const seenUserIds = new Set();

    const mergedStaff = rawStaff
      .filter(st => !removedIds?.has(Number(_staffId(st))) && !_isStaffCancelled(st))
      .map(st => {
        const sid  = Number(_staffId(st));
        seenUserIds.add(sid);
        const live = liveByUser.get(sid);
        return {
          id:           sid,
          name:         _staffName(st),
          status:       live?.status || st.status || 'pending',
          assignmentId: live?.assignmentId ?? null,
          clockIn:      live?.clockIn ?? null,
          clockOut:     live?.clockOut ?? null,
        };
      });

    /* Include any live assignments added outside rota endpoints */
    liveAssigs.forEach(a => {
      if (!a.userId || seenUserIds.has(a.userId) || removedIds?.has(a.userId)) return;
      mergedStaff.push({
        id:           a.userId,
        name:         a.name,
        status:       a.status,
        assignmentId: a.assignmentId,
        clockIn:      a.clockIn,
        clockOut:     a.clockOut,
      });
    });

    grid[loc.id].push({
      uid,
      kind:             'rota',
      rotaShiftId:      entry.rota_shift_id,
      publishedShiftId: pubId,
      liveShiftId:      pubId,
      shiftStatus:      liveShiftObj?.status && _isCancelled(liveShiftObj.status) ? 'cancelled' : entry.status,
      staff:            mergedStaff,
      startIso:         entry.start,
      endIso:           entry.end,
      start:            _isoToHHMM(entry.start),
      end:              _isoToHHMM(entry.end),
      description:      entry.description || liveShiftObj?.description || descCache[entry.rota_shift_id] || null,
      latitude:         loc.latitude ?? locObj.latitude ?? liveShiftObj?.latitude ?? 0,
      longitude:        loc.longitude ?? locObj.longitude ?? liveShiftObj?.longitude ?? 0,
    });
  });

  /* 2. Add standalone One-off live shifts not already represented by a published rota shift */
  _liveWeekShifts.forEach(s => {
    if (_isCancelled(s.status)) return;
    const sid = Number(s.id);
    if (linkedPublishedIds.has(sid)) return;

    const locObj = _findOrCreateLocationForLiveShift(s);
    if (!locObj) return;
    if (locObj.synthetic) locsChanged = true;
    if (!grid[locObj.id]) grid[locObj.id] = [];

    const uid = `live:${sid}`;
    const removedIds = _locallyRemovedStaff.get(uid);
    const liveAssigs = (_liveAssignmentsByShift.get(sid) || [])
      .filter(a => !removedIds?.has(Number(a.userId)) && !_isStaffCancelled(a));

    const staff = liveAssigs.map(a => ({
      id:           a.userId,
      name:         a.name,
      status:       a.status,
      assignmentId: a.assignmentId,
      clockIn:      a.clockIn,
      clockOut:     a.clockOut,
    }));

    grid[locObj.id].push({
      uid,
      kind:             'oneoff',
      isRecurring:      Boolean(s.is_recurring || s.parent_id),
      rotaShiftId:      null,
      publishedShiftId: null,
      liveShiftId:      sid,
      shiftStatus:      s.status || 'active',
      staff,
      startIso:         s.start,
      endIso:           s.end,
      start:            _isoToHHMM(s.start),
      end:              _isoToHHMM(s.end),
      description:      s.description || s.notes || null,
      latitude:         s.latitude ?? locObj.latitude ?? 0,
      longitude:        s.longitude ?? locObj.longitude ?? 0,
    });
  });

  if (locsChanged) _rebuildCompanyNormaliser();
  return grid;
}

// ── SUB-COMPANY & FILTER HELPERS ──────────────────────────────────
function _getCompanies() {
  const set = new Set();
  _locations.forEach(l => set.add(l.company || 'Other'));
  return Array.from(set).sort((a, b) => {
    if (a === 'Other') return 1;
    if (b === 'Other') return -1;
    return a.localeCompare(b);
  });
}

function _locationsForCompany(company, realOnly = false) {
  const list = _locations.filter(l => {
    if (realOnly && l.synthetic) return false;
    if (company && company !== 'ALL' && (l.company || 'Other') !== company) return false;
    return true;
  });
  return list.sort((a, b) => a.name.localeCompare(b.name));
}

function _matchesToolbarFilters(shift, loc) {
  if (_activeLocFilter !== 'ALL' && String(loc.id) !== String(_activeLocFilter)) return false;

  if (_activeStatusFilter !== 'ALL') {
    const shStatus = _deriveShiftStatus(shift);
    const staffStatuses = (shift.staff || []).map(st => _deriveStaffStatus(st, shift));
    const activeStaff = (shift.staff || []).filter(st => !_isStaffCancelled(st));

    switch (_activeStatusFilter) {
      case 'unassigned':
        if (shStatus === 'cancelled' || activeStaff.length > 0) return false;
        break;
      case 'upcoming':
        if (shStatus !== 'upcoming') return false;
        break;
      case 'ongoing':
        if (shStatus !== 'ongoing') return false;
        break;
      case 'completed':
        if (shStatus !== 'completed' && !staffStatuses.includes('Completed')) return false;
        break;
      case 'missed_out':
        if (!staffStatuses.includes('Missed clock out')) return false;
        break;
      case 'no_show':
        if (!staffStatuses.includes('No show')) return false;
        break;
      case 'cancelled':
        if (shStatus !== 'cancelled' && !staffStatuses.includes('Cancelled')) return false;
        break;
      case 'oneoff':
        if (shift.isRecurring) return false;
        break;
      case 'recurring':
        if (!shift.isRecurring) return false;
        break;
    }
  }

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

function _findShiftByUid(uid, locId = null) {
  if (!uid) return null;
  if (locId != null && _rota[locId]) {
    const found = _rota[locId].find(s => s.uid === uid);
    if (found) return { shift: found, locId };
  }
  for (const [lid, list] of Object.entries(_rota)) {
    const found = (list || []).find(s => s.uid === uid);
    if (found) return { shift: found, locId: lid };
  }
  return null;
}

function _staffShifts(userId) {
  let shifts = 0, hours = 0;
  Object.values(_rota).forEach(list => (list || []).forEach(s => {
    if (_isCancelled(s.shiftStatus)) return;
    if ((s.staff || []).some(st => Number(_staffId(st)) === Number(userId) && !_isStaffCancelled(st))) {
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
      (s.staff || []).forEach(st => {
        if (!_isStaffCancelled(st)) staffSet.add(Number(_staffId(st)));
      });
    });
  });
  return { staff: staffSet.size, shifts: totalShifts, hours: Math.round(totalHours) };
}

// ── ENTRY POINT ──────────────────────────────────────────────────
export async function renderRotaPage() {
  const currentMon    = _mondayOf(new Date());
  _weekStartIso       = _isoDate(currentMon);
  _monthOffset        = _monthOffsetForDate(currentMon);
  _activeCell         = null;
  _currentRota        = null;
  _rotaDetailCache    = null;
  _rota               = {};
  _liveWeekShifts     = [];
  _liveAssignmentsByShift = new Map();
  _apiRotas           = [];
  _activeLocFilter    = 'ALL';
  _activeStatusFilter = 'ALL';
  _rotaSearchQ        = '';
  _collapsedCompanies.clear();

  _builderRequestGen += 1;
  _showBuilder();
  _renderWeekSelect();

  const gridEl = document.getElementById('rb-rota-grid');
  if (gridEl) {
    gridEl.innerHTML = `<div class="rb-empty-note">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>Loading weekly schedule…
    </div>`;
  }

  try {
    await _loadLocations();
  } catch (e) {
    console.error('Failed to load locations', e);
  }

  _loadStaff().catch(e => console.error('Failed to load staff list', e));

  await _openWeekByStart(_weekStartIso);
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

// ── SINGLE WEEK SELECTOR ──────────────────────────────────────────
window.rbStepWeek = async function(deltaWeeks) {
  const nextMonIso = _addDaysIso(_activeWeekBounds().weekStart, deltaWeeks * 7);
  await _openWeekByStart(nextMonIso);
};

window.rbJumpToday = async function() {
  const todayMonIso = _isoDate(_mondayOf(new Date()));
  await _openWeekByStart(todayMonIso);
};

window.rbSelectWeek = async function(monIso) {
  if (!monIso) return;
  await _openWeekByStart(monIso);
};

function _renderWeekSelect() {
  const sel = document.getElementById('rb-week-select');
  if (!sel) return;
  const anchorMon = _isoDate(_mondayOf(new Date()));
  const selectedMon = _weekStartIso || anchorMon;

  const weeks = new Set();
  for (let i = -12; i <= 16; i++) {
    weeks.add(_addDaysIso(anchorMon, i * 7));
  }
  weeks.add(selectedMon);

  const sorted = [...weeks].sort();
  sel.innerHTML = sorted.map(monIso => {
    const sunIso = _addDaysIso(monIso, 6);
    const yr = new Date(sunIso + 'T00:00:00').getFullYear();
    const tag = monIso === anchorMon ? ' (This week)' : '';
    return `<option value="${monIso}">${_fmtRange(monIso, sunIso)} ${yr}${tag}</option>`;
  }).join('');
  sel.value = selectedMon;
}

function _applyReadOnlyState() {
  const pub = _isPublished();
  const hasDraftRota = !!_currentRota && !pub;

  const pubBtn = document.getElementById('rb-header-publish-btn');
  if (pubBtn) {
    pubBtn.style.display = pub ? 'none' : '';
    pubBtn.disabled = !hasDraftRota;
    pubBtn.title = hasDraftRota
      ? 'Send this week\'s shifts to staff'
      : 'Add a shift to this week first';
  }

  const unpubBtn = document.getElementById('rb-header-unpublish-btn');
  if (unpubBtn) {
    unpubBtn.style.display = (_currentRota && pub) ? '' : 'none';
  }
}

async function _openWeekByStart(monIso) {
  _weekStartIso = monIso;
  _renderWeekSelect();

  const monDate = new Date(monIso + 'T00:00:00');
  let matching = null;
  try {
    const rotas = await fetchRotasByMonth(monDate.getMonth() + 1, monDate.getFullYear());
    _apiRotas = Array.isArray(rotas) ? rotas : [];
    matching = _apiRotas.find(r => r.week_start === monIso) || null;
  } catch {
    matching = null;
  }

  if (matching) await window.rotaOpenBuilder(matching.id);
  else          await _openStandaloneWeek(monIso);
}

// ── OPEN WEEK ─────────────────────────────────────────────────────
async function _openStandaloneWeek(monIso) {
  const requestGen = ++_builderRequestGen;
  window.rbClosePanel();
  _currentRota     = null;
  _rotaDetailCache = null;
  _weekStartIso    = monIso;
  _rota            = {};

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = 'Weekly Rota';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) {
    badgeEl.textContent = 'Draft';
    badgeEl.className = 'rota-status-badge rota-status-draft';
    badgeEl.style.display = 'inline-block';
  }
  _applyReadOnlyState();

  const gridEl = document.getElementById('rb-rota-grid');
  if (gridEl) {
    gridEl.innerHTML = `<div class="rb-empty-note">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>Loading shifts…
    </div>`;
  }

  await _loadLiveWeekData(monIso);
  if (requestGen !== _builderRequestGen) return;

  _rota = _buildUnifiedGrid(null);
  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();
}

window.rotaOpenBuilder = async function(rotaId) {
  const requestGen = ++_builderRequestGen;
  window.rbClosePanel();
  _currentRota     = null;
  _rotaDetailCache = null;
  _rota            = {};

  _showBuilder();

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = 'Weekly Rota';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) badgeEl.style.display = 'none';

  const gridEl = document.getElementById('rb-rota-grid');
  if (gridEl) {
    gridEl.innerHTML = `<div class="rb-empty-note">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>Loading rota &amp; live shifts…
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
    if (gridEl) gridEl.innerHTML = `<div class="rb-empty-note rb-error-note">Failed to load rota — ${e.message}</div>`;
    return;
  }
  if (requestGen !== _builderRequestGen) return;

  _weekStartIso = detail.week_start;
  _renderWeekSelect();
  await _loadLiveWeekData(detail.week_start);
  if (requestGen !== _builderRequestGen) return;

  _applyRotaDetail(detail);
};

function _applyRotaDetail(detail) {
  _rotaDetailCache = detail;
  _currentRota = {
    id: detail.id, name: detail.name, status: detail.status,
    weekStart: detail.week_start, weekEnd: detail.week_end,
  };
  _weekStartIso = detail.week_start;
  _rota = _buildUnifiedGrid(detail);

  const tEl = document.getElementById('rb-title-text');
  if (tEl) tEl.textContent = 'Weekly Rota';
  const badgeEl = document.getElementById('rb-title-badge');
  if (badgeEl) {
    const { cls, label } = _statusStyle(detail.status);
    badgeEl.textContent = label;
    badgeEl.className = `rota-status-badge ${cls}`;
    badgeEl.style.display = 'inline-block';
  }

  _renderLocationFilter();
  _renderSummary();
  _renderRotaGrid();
  _applyReadOnlyState();
}

async function _refreshCurrentWeek({ keepPanel = false, keepModal = false } = {}) {
  const keepCell = _activeCell;
  const { weekStart } = _activeWeekBounds();

  try {
    const [detail] = await Promise.all([
      _currentRota ? fetchRotaDetail(_currentRota.id) : Promise.resolve(null),
      _loadLiveWeekData(weekStart),
    ]);

    if (detail) {
      _applyRotaDetail(detail);
    } else {
      _rota = _buildUnifiedGrid(null);
      _renderLocationFilter();
      _renderSummary();
      _renderRotaGrid();
    }

    if (keepPanel) {
      _activeCell = keepCell;
      const panelOpen = document.getElementById('rb-assign-panel')?.classList.contains('rb-panel-open');
      if (_activeCell && panelOpen && _activeShift()) {
        _renderAssigned();
        _renderStaffList(document.getElementById('rb-staff-search')?.value || '');
      } else {
        window.rbClosePanel();
      }
    }

    if (keepModal && _detailUid) {
      const found = _findShiftByUid(_detailUid, _detailLocId);
      if (found) {
        _detailLocId = found.locId;
        _renderDetailAssigned();
        _renderDetailStaffList(document.getElementById('sd-staff-search')?.value || '');
      } else {
        closeModal('modal-shift-detail');
      }
    }
  } catch (e) {
    if (window.showToast) window.showToast('Failed to refresh — ' + (e.message || ''));
  }
}

// ── TOOLBAR FILTERS & COLLAPSIBLE DROPDOWNS ───────────────────────
function _renderLocationFilter() {
  const sel = document.getElementById('rb-location-filter');
  if (!sel) return;

  const locs = _locationsForCompany('ALL', false);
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
  _collapsedCompanies.set(company, !currentlyCollapsed);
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

window.rbSetStatusFilter = function(status) {
  _activeStatusFilter = status || 'ALL';
  _renderSummary();
  _renderRotaGrid();
};

window.rbOnSearchInput = function(val) {
  _rotaSearchQ = (val || '').trim();
  _renderSummary();
  _renderRotaGrid();
};

window.rbClearFilters = function() {
  _activeLocFilter    = 'ALL';
  _activeStatusFilter = 'ALL';
  _rotaSearchQ        = '';
  const inp = document.getElementById('rb-search-input');
  if (inp) inp.value = '';
  const stSel = document.getElementById('rb-status-filter');
  if (stSel) stSel.value = 'ALL';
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

// ── 8-COLUMN VENUE × DAY ROTA GRID (COLLAPSED BY DEFAULT PER SUB-COMPANY) ─
function _renderRotaGrid() {
  const wl = document.getElementById('rb-week-label');
  if (wl) wl.textContent = _getWeekLabel();

  const grid = document.getElementById('rb-rota-grid');
  if (!grid) return;

  const weekDates = _getWeekDates();
  const weekIsos  = weekDates.map(_isoDate);
  const todayIso  = _isoDate(new Date());

  const allCompanies  = _getCompanies();
  const hasAnyFilters = _activeLocFilter !== 'ALL' || _activeStatusFilter !== 'ALL' || !!_rotaSearchQ;
  const q             = _rotaSearchQ.toLowerCase();

  const companyMap = new Map();
  const ensureComp = c => {
    if (!companyMap.has(c)) {
      const byDay = {};
      weekIsos.forEach(iso => { byDay[iso] = []; });
      companyMap.set(c, { byDay, byLoc: new Map(), extra: [], totalShifts: 0, totalHours: 0, alertCount: 0 });
    }
    return companyMap.get(c);
  };
  const ensureLocBucket = (compBucket, locId) => {
    const key = String(locId);
    if (!compBucket.byLoc.has(key)) {
      const byDay = {};
      weekIsos.forEach(iso => { byDay[iso] = []; });
      compBucket.byLoc.set(key, { byDay, totalShifts: 0, totalHours: 0 });
    }
    return compBucket.byLoc.get(key);
  };

  _locations.forEach(loc => {
    const comp = loc.company || 'Other';
    (_rota[loc.id] || []).forEach(s => {
      if (!_matchesToolbarFilters(s, loc)) return;
      const bucket    = ensureComp(comp);
      const locBucket = ensureLocBucket(bucket, loc.id);
      const dayIso    = _isoToDateStr(s.startIso);
      const hrs       = _calcHours(s.start, s.end);
      if (bucket.byDay[dayIso]) bucket.byDay[dayIso].push({ shift: s, loc });
      else bucket.extra.push({ shift: s, loc });
      if (locBucket.byDay[dayIso]) locBucket.byDay[dayIso].push(s);
      bucket.totalShifts++;
      bucket.totalHours += hrs;
      locBucket.totalShifts++;
      locBucket.totalHours += hrs;
      if ((s.staff || []).some(st => ['Missed clock out', 'No show'].includes(_deriveStaffStatus(st, s)))) {
        bucket.alertCount++;
      }
    });
  });

  let companiesToShow = [];
  if (hasAnyFilters) {
    companiesToShow = allCompanies.filter(c => {
      if (companyMap.has(c) && companyMap.get(c).totalShifts > 0) return true;
      if (_activeLocFilter !== 'ALL') {
        const picked = _locations.find(l => String(l.id) === String(_activeLocFilter));
        return picked && (picked.company || 'Other') === c;
      }
      if (_activeStatusFilter !== 'ALL') return false;
      if (q) {
        if (c.toLowerCase().includes(q)) return true;
        return _locationsForCompany(c, false).some(l => l.name.toLowerCase().includes(q));
      }
      return false;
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
          : 'No locations or shifts loaded yet. Click <strong>Add shift</strong> to get started.'}
      </div>`;
    return;
  }

  /* Collapsed by default unless explicitly expanded or actively filtered */
  const isCompanyCollapsed = company => {
    if (_collapsedCompanies.has(company)) return _collapsedCompanies.get(company);
    if (hasAnyFilters) return false;
    return true;
  };

  const allCollapsed = companiesToShow.every(isCompanyCollapsed);
  const controlsHtml = companiesToShow.length > 0
    ? `<div class="rb-grid-controls">
        <button type="button" class="rb-btn rb-btn-ghost rb-btn-sm" onclick="window.rbToggleAllCompanies(${!allCollapsed})">
          ${allCollapsed ? 'Expand all companies' : 'Collapse all companies'}
        </button>
      </div>`
    : '';

  const renderShiftCard = (s, loc) => {
    const cancelled = _isCancelled(s.shiftStatus);
    const shStatus  = _deriveShiftStatus(s);
    const startDay  = _isoToDateStr(s.startIso);
    const endDay    = _isoToDateStr(s.endIso);
    const overnight = endDay && startDay && endDay !== startDay;
    const uidJs     = _escapeJsStr(s.uid);
    const locIdJs   = _escapeJsStr(String(loc.id));

    const tags = [];
    if (s.isRecurring) tags.push(`<span class="rb-mini-tag rb-tag-recurring">Recurring</span>`);
    else               tags.push(`<span class="rb-mini-tag rb-tag-oneoff">One-off</span>`);
    if (cancelled)                   tags.push(`<span class="rb-cancelled-badge">Cancelled</span>`);
    else if (shStatus === 'ongoing') tags.push(`<span class="rb-mini-tag rb-tag-ongoing">Ongoing</span>`);

    const staffRows = (s.staff || []).length
      ? (s.staff || []).map(st => {
          const stId = Number(_staffId(st));
          const staffCancelled = cancelled || _isStaffCancelled(st);
          const derived = _deriveStaffStatus(st, s);
          const chipCls = _staffChipClass(st, s);
          const dotHtml = s.liveShiftId
            ? `<span class="rb-staff-dot ${_staffDotClass(derived)}" title="${_escapeHtml(derived)}${st.clockIn ? ` · In ${_fmtClockIso(st.clockIn)}` : ''}${st.clockOut ? ` · Out ${_fmtClockIso(st.clockOut)}` : ''}"></span>`
            : '';
          const clockHtml = (st.clockIn || st.clockOut)
            ? `<div class="rb-staff-clock-times">In ${_fmtClockIso(st.clockIn)} · Out ${_fmtClockIso(st.clockOut)}</div>`
            : '';
          const nameHtml = `<span>${_escapeHtml(_staffName(st))}</span>`;
          const removeBtn = staffCancelled ? '' : `
            <button class="rb-shift-staff-remove" title="Remove from shift" onclick="event.stopPropagation(); window.rbRemoveStaff(${stId}, '${uidJs}')">
              <svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
            </button>`;
          return `<div class="rb-shift-staff-name ${chipCls}">
            <div class="rb-staff-main">
              <span class="rb-staff-label-wrap">${dotHtml}${nameHtml}</span>
              ${clockHtml}
            </div>${removeBtn}
          </div>`;
        }).join('')
      : `<div class="rb-shift-unassigned">Unassigned</div>`;

    const canDelete = !cancelled;
    const delTitle  = s.kind === 'oneoff' || _isPublished() ? 'Cancel shift' : 'Remove shift';
    const delBtn = !canDelete ? '' : `
      <button class="rb-shift-col-del" title="${delTitle}" onclick="event.stopPropagation(); window.rbDeleteShift('${uidJs}')">
        <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
      </button>`;

    const assignBtn = cancelled
      ? `<button class="rb-assign-btn-v rb-assign-btn-disabled" disabled title="This shift is cancelled">Assign</button>`
      : `<button class="rb-assign-btn-v" onclick="event.stopPropagation(); window.rbOpenAssignPanel('${uidJs}', '${locIdJs}')">
          <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>
          Assign
        </button>`;

    return `
      <div class="rb-shift-card${cancelled ? ' rb-shift-card-cancelled' : ''}" onclick="window.rbOpenShiftDetail('${uidJs}', '${locIdJs}')" title="View shift & attendance details">
        <div class="rb-shift-card-top">
          <div class="rb-shift-time-pop">
            ${_fmt24h(s.start)}<span class="rb-shift-time-sep">→</span>${_fmt24h(s.end)}${overnight ? `<span class="rb-overnight-tag">+1d</span>` : ''}
          </div>
          ${delBtn}
        </div>
        ${tags.length ? `<div class="rb-card-tags">${tags.join('')}</div>` : ''}
        <div class="rb-shift-staff-list">${staffRows}</div>
        ${assignBtn}
      </div>`;
  };

  const sectionsHtml = companiesToShow.map(company => {
    const data = companyMap.get(company);
    const companyLocs = _locationsForCompany(company, false);
    const companyLocCount = companyLocs.length;
    const compJs = _escapeJsStr(company);
    const isCollapsed = isCompanyCollapsed(company);

    let gridBodyHtml = '';
    if (!isCollapsed) {
      let venuesToShow = companyLocs.filter(loc => {
        const locBucket = data.byLoc.get(String(loc.id));
        const hasShifts = locBucket && locBucket.totalShifts > 0;
        if (!hasAnyFilters) return true;
        if (_activeLocFilter !== 'ALL') return String(loc.id) === String(_activeLocFilter);
        if (_activeStatusFilter !== 'ALL') return hasShifts;
        if (q) return hasShifts || loc.name.toLowerCase().includes(q) || company.toLowerCase().includes(q);
        return true;
      });

      venuesToShow = [...venuesToShow].sort((a, b) => {
        const sa = data.byLoc.get(String(a.id))?.totalShifts || 0;
        const sb = data.byLoc.get(String(b.id))?.totalShifts || 0;
        if ((sa > 0) !== (sb > 0)) return sb > 0 ? 1 : -1;
        return a.name.localeCompare(b.name);
      });

      const headerRowHtml = `
        <div class="rb-venue-col-head">
          <span class="rb-day-col-dow">Venue</span>
          <span class="rb-venue-col-sub">${venuesToShow.length} venue${venuesToShow.length !== 1 ? 's' : ''}</span>
        </div>
        ${weekDates.map((d, i) => {
          const dayIso   = weekIsos[i];
          const dayCount = (data.byDay[dayIso] || []).length;
          const isToday  = dayIso === todayIso;
          return `
            <div class="rb-day-col-head${isToday ? ' rb-day-today' : ''}${dayCount ? ' rb-day-has-shift' : ''}">
              <div class="rb-day-col-title">
                <span class="rb-day-col-dow">${_WEEKDAY_SHORT[d.getDay()]}</span>
                <span class="rb-day-col-date">${_fmtDate(d)}</span>
              </div>
              <span class="rb-day-col-count">${dayCount}</span>
            </div>`;
        }).join('')}`;

      const rowsHtml = venuesToShow.length
        ? venuesToShow.map(loc => {
            const locBucket = data.byLoc.get(String(loc.id)) || { byDay: {}, totalShifts: 0, totalHours: 0 };
            const locIdJs   = _escapeJsStr(String(loc.id));

            const safeColor = loc.color && /^#[0-9a-fA-F]{3,8}$/.test(loc.color) ? loc.color : '';
            const venueStyle = safeColor
              ? ` style="border-left:4px solid ${safeColor};background:${safeColor}14"`
              : '';
            const colorPickerHtml = loc.synthetic
              ? ''
              : `<input type="color" class="rb-loc-color-picker" value="${safeColor || '#038992'}" title="Set location color" aria-label="Set color for ${_escapeHtml(loc.name)}" onchange="window.rbSetLocationColor('${locIdJs}', this.value)">`;

            const venueCellHtml = `
              <div class="rb-venue-cell"${venueStyle}>
                <div class="rb-venue-head-row">
                  <div class="rb-venue-name" title="${_escapeHtml(loc.name)}">${_escapeHtml(loc.name)}</div>
                  ${colorPickerHtml}
                </div>
                <div class="rb-venue-meta">
                  ${locBucket.totalShifts > 0
                    ? `<span>${locBucket.totalShifts} shift${locBucket.totalShifts !== 1 ? 's' : ''}</span> · <span>${Math.round(locBucket.totalHours)}h</span>`
                    : `<span class="rb-venue-meta-empty">No shifts</span>`}
                </div>
              </div>`;

            const dayCellsHtml = weekDates.map((d, i) => {
              const dayIso     = weekIsos[i];
              const isToday    = dayIso === todayIso;
              const cellShifts = [...(locBucket.byDay[dayIso] || [])].sort((a, b) =>
                a.startIso.localeCompare(b.startIso)
              );
              const cardsHtml = cellShifts.map(s => renderShiftCard(s, loc)).join('');
              const addBtnHtml = loc.synthetic
                ? ''
                : `<button type="button" class="rb-day-add-btn rb-cell-add-btn" onclick="window.rbOpenAddShift('${locIdJs}', '${compJs}', '${dayIso}')">
                    <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
                    Add
                  </button>`;

              return `
                <div class="rb-grid-cell${isToday ? ' rb-day-today' : ''}${cellShifts.length ? ' rb-cell-has-shift' : ''}">
                  ${cardsHtml}
                  ${addBtnHtml}
                </div>`;
            }).join('');

            return venueCellHtml + dayCellsHtml;
          }).join('')
        : `<div class="rb-grid-empty-row">No venues in this sub-company.</div>`;

      gridBodyHtml = `
        <div class="rb-week-grid-wrap">
          <div class="rb-week-grid">
            ${headerRowHtml}
            ${rowsHtml}
          </div>
        </div>`;
    }

    const alertPill = data.alertCount
      ? `<span class="rb-company-stat-pill" style="background:var(--amber-bg);color:var(--amber);border-color:#fde68a">${data.alertCount} alert${data.alertCount !== 1 ? 's' : ''}</span>`
      : '';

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
              ${alertPill}
            </div>
          </div>
          <button type="button" class="rb-btn rb-btn-sm" onclick="event.stopPropagation(); window.rbOpenAddShift(null, '${compJs}')">
            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
            Add shift
          </button>
        </div>
        ${gridBodyHtml}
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
  if (d)  d.value  = _activeWeekBounds().weekStart;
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
  const { id, name, weekStart } = _currentRota;
  showConfirm({
    title: 'Delete this rota?',
    message: `"${name}" and every rota shift/assignment in it will be permanently deleted. This can't be undone.`,
    confirmLabel: 'Delete rota',
    variant: 'danger',
    onConfirm: async () => {
      try {
        await deleteRota(id);
        if (window.showToast) window.showToast('Rota deleted');
        _apiRotas = _apiRotas.filter(r => String(r.id) !== String(id));
        const rotas = await _loadAndRenderMonth();
        const sameWeek = rotas.find(r => r.week_start === weekStart);
        if (sameWeek) await window.rotaOpenBuilder(sameWeek.id);
        else          await _openStandaloneWeek(weekStart);
      } catch (e) {
        if (window.showToast) window.showToast('Failed to delete rota — ' + (e.message || ''));
      }
    },
  });
};

// ── UNIFIED ADD SHIFT PANEL (ROTA SHIFT OR ONE-OFF LIVE SHIFT) ────
function _populateAddShiftLocations(company, preselectedLocId = null, searchQuery = '') {
  const locSel = document.getElementById('rb-shift-loc');
  const hintEl = document.getElementById('rb-shift-loc-hint');
  if (!locSel) return;

  const q = (searchQuery || '').trim().toLowerCase();
  const companyLocs = _locationsForCompany(company, true);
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
      : `No saved locations found under ${company}.`;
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

window.rbSetAddShiftMode = function(mode) {
  _addShiftMode = mode === 'recurring' ? 'recurring' : 'oneoff';
  document.querySelectorAll('.rb-mode-btn').forEach(b => {
    b.classList.toggle('active', b.dataset.mode === _addShiftMode);
  });
  const noteEl = document.getElementById('rb-shift-mode-note');
  if (noteEl) {
    noteEl.textContent = _addShiftMode === 'recurring'
      ? 'Repeats weekly on this day and time (future weeks are generated automatically).'
      : 'Creates a single shift on the selected date.';
  }
};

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

window.rbSetLocationColor = async function(locId, color) {
  const loc = _locations.find(l => String(l.id) === String(locId));
  if (!loc || loc.synthetic) return;
  const prev = loc.color;
  loc.color = color || null;
  _renderRotaGrid();
  try {
    await editLocation(loc.id, { color: loc.color });
    if (window.showToast) window.showToast(`Updated color for ${loc.name} ✓`);
  } catch (e) {
    loc.color = prev;
    _renderRotaGrid();
    if (window.showToast) window.showToast('Failed to save location color — ' + (e.message || ''));
  }
};

window.rbOpenAddShift = function(locId = null, companyName = null, dayIso = null) {
  window.rbClosePanel();

  _addShiftMode = 'oneoff';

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

  const { weekStart } = _activeWeekBounds();

  const preselectedLoc = locId != null ? _locations.find(l => String(l.id) === String(locId) && !l.synthetic) : null;
  const companies = _getCompanies().filter(c => _locationsForCompany(c, true).length > 0);
  const initialCompany = preselectedLoc
    ? preselectedLoc.company
    : (companyName && companies.includes(companyName))
      ? companyName
      : (companies[0] || 'Other');

  const targetDay    = dayIso || weekStart;
  const defaultStart = `${targetDay}T09:00`;
  const defaultEnd   = `${targetDay}T17:00`;

  const listEl = document.getElementById('rb-staff-list-scroll');
  if (listEl) {
    listEl.innerHTML = `
      <div style="padding:0 0 1rem">
        <div class="rb-field">
          <label>Repeat</label>
          <div class="rb-mode-toggle">
            <button type="button" class="rb-mode-btn active" data-mode="oneoff" onclick="window.rbSetAddShiftMode('oneoff')">One-off</button>
            <button type="button" class="rb-mode-btn" data-mode="recurring" onclick="window.rbSetAddShiftMode('recurring')">Recurring (weekly)</button>
          </div>
          <div id="rb-shift-mode-note" class="rb-field-hint"></div>
        </div>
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
          <input type="datetime-local" id="rb-shift-start" value="${defaultStart}">
        </div>
        <div class="rb-field">
          <label for="rb-shift-end">End date &amp; time <span style="color:var(--red)">*</span></label>
          <input type="datetime-local" id="rb-shift-end" value="${defaultEnd}">
        </div>
        <div class="rb-field">
          <label for="rb-shift-desc">Description / notes <span style="color:var(--red)">*</span></label>
          <textarea id="rb-shift-desc" class="rb-shift-desc-area" rows="4" maxlength="2000"
            placeholder="e.g. Door security — check ID at entrance, radio check every hour…"></textarea>
        </div>
        <div id="rb-shift-error" style="display:none;color:var(--red);font-size:12px;margin-top:4px"></div>
      </div>`;
    _populateAddShiftLocations(initialCompany, preselectedLoc?.id ?? null, '');
    window.rbSetAddShiftMode('oneoff');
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

  const startDateObj = parseUKDate(startDT);
  const endDateObj   = parseUKDate(endDT);
  const startIso = startDateObj ? startDateObj.toISOString() : null;
  const endIso   = endDateObj ? endDateObj.toISOString() : null;

  const btn = document.querySelector('#rb-panel-footer .rb-btn-primary');
  if (errEl) errEl.style.display = 'none';
  if (btn) { btn.textContent = 'Adding…'; btn.disabled = true; }

  try {
    const locObj = _locations.find(l => String(l.id) === String(locId));
    if (!locObj) throw new Error('Selected location not found.');
    const isRecurring = _addShiftMode === 'recurring';

    if (isRecurring) {
      const session = getSession();
      const picture = locObj.picture ? locObj.picture.replace(`${API_BASE}/`, '') : null;
      await createShift({
        place_name:   locObj.name,
        address:      locObj.address || '',
        postcode:     locObj.postcode || '',
        company:      locObj.rawCompany || locObj.company || '',
        latitude:     String(locObj.latitude ?? ''),
        longitude:    String(locObj.longitude ?? ''),
        start:        startIso,
        end:          endIso,
        created_by:   session?.user_id,
        description:  desc,
        is_recurring: true,
        ...(picture ? { picture } : {}),
      });
    } else {
      if (!_currentRota) {
        const { weekStart, weekEnd } = _activeWeekBounds();
        const createdRota = await createRota({
          name:       `Week of ${weekStart}`,
          week_start: weekStart,
          week_end:   weekEnd,
        });
        _currentRota = {
          id:        createdRota.id,
          name:      createdRota.name,
          status:    createdRota.status || 'draft',
          weekStart: createdRota.week_start || weekStart,
          weekEnd:   createdRota.week_end   || weekEnd,
        };
      }
      const payload = { location_id: Number(locId), description: desc, start: startIso, end: endIso };
      const created = _isPublished()
        ? await createRotaShiftPublished(_currentRota.id, payload)
        : await createRotaShift(_currentRota.id, payload);
      const newId = created?.rota_shift_id ?? created?.id;
      if (newId) _rememberShiftDesc(newId, desc);
    }

    /* Expand the company dropdown where the shift was added so the user sees it immediately */
    if (locObj?.company) _collapsedCompanies.set(locObj.company, false);

    window.rbClosePanel();
    if (window.showToast) {
      window.showToast(isRecurring
        ? 'Recurring shift created ✓'
        : (_isPublished() ? 'Shift added & sent to staff ✓' : 'Shift saved to draft — publish when ready ✓'));
    }
    await _refreshCurrentWeek();
  } catch (e) {
    showErr(e.message || 'Failed to add shift. Please try again.');
    if (btn) { btn.textContent = 'Add shift'; btn.disabled = false; }
  }
};

// ── DELETE / CANCEL SHIFT (ROTA OR ONE-OFF) ───────────────────────
window.rbDeleteShift = function(uid) {
  const found = _findShiftByUid(uid);
  if (!found) return;
  const { shift } = found;
  const isCancel = shift.kind === 'oneoff' || _isPublished();

  showConfirm({
    title: isCancel ? 'Cancel shift?' : 'Remove shift?',
    message: isCancel
      ? 'This shift will be cancelled and removed from the portal.'
      : 'This shift will be permanently removed from the draft rota.',
    confirmLabel: isCancel ? 'Cancel shift' : 'Remove shift',
    variant: 'danger',
    onConfirm: async () => {
      try {
        if (shift.kind === 'oneoff') {
          await cancelShift(shift.liveShiftId);
        } else if (_isPublished()) {
          await cancelRotaShiftPublished(shift.rotaShiftId);
        } else {
          await deleteRotaShift(shift.rotaShiftId);
        }
        if (window.showToast) window.showToast(isCancel ? 'Shift removed' : 'Shift removed');
        closeModal('modal-shift-detail');
        await _refreshCurrentWeek();
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${isCancel ? 'cancel' : 'remove'} shift — ` + (e.message || ''));
      }
    },
  });
};

// ── PUBLISH / UNPUBLISH ROTA ──────────────────────────────────────
window.rbPublish = function() {
  if (!_currentRota) return;
  if (_isPublished()) {
    if (window.showToast) window.showToast('This week is already published.');
    return;
  }
  showConfirm({
    title: 'Publish this week?',
    message: 'All draft shifts and assigned staff for this week will be sent to staff on their apps.',
    confirmLabel: 'Publish week',
    variant: 'primary',
    onConfirm: async () => {
      try {
        await publishRota(_currentRota.id);
        if (window.showToast) window.showToast('Week published & sent to staff ✓');
        await window.rotaOpenBuilder(_currentRota.id);
      } catch (e) {
        if (window.showToast) window.showToast('Failed to publish — ' + (e.message || ''));
      }
    },
  });
};

window.rbUnpublish = function() {
  if (!_currentRota || !_isPublished()) return;
  showConfirm({
    title: 'Unpublish this week?',
    message: 'Published shifts will be withdrawn from staff apps and this week will return to Draft.',
    confirmLabel: 'Unpublish week',
    variant: 'danger',
    onConfirm: async () => {
      try {
        await unpublishRota(_currentRota.id);
        if (window.showToast) window.showToast('Week unpublished — returned to Draft');
        await window.rotaOpenBuilder(_currentRota.id);
      } catch (e) {
        if (window.showToast) window.showToast('Failed to unpublish — ' + (e.message || ''));
      }
    },
  });
};

// ── ASSIGN STAFF SLIDE-IN PANEL (ROTA OR ONE-OFF) ─────────────────
function _activeShift() {
  if (!_activeCell) return null;
  return _findShiftByUid(_activeCell.uid, _activeCell.locId)?.shift || null;
}

window.rbOpenAssignPanel = async function(uid, locId) {
  window.rbClosePanel();

  _activeCell       = { uid, locId };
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
      <span class="rb-meta-tag">${_fmt24h(shift.start)} → ${_fmt24h(shift.end)}</span>`;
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
      if (_activeCell?.uid === uid && listEl) {
        listEl.innerHTML = `<div style="padding:2rem;text-align:center;color:var(--red);font-size:13px">Failed to load staff — ${e.message}</div>`;
      }
      return;
    }
    if (_activeCell?.uid !== uid) return;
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
  const uidJs = _escapeJsStr(shift.uid);
  sec.innerHTML = `<div class="rb-panel-section-lbl">Assigned (${assigned.length})</div>
    ${assigned.map(st => {
      const id   = Number(_staffId(st));
      const name = _staffName(st);
      return `
      <div class="rb-assigned-row">
        <div class="rb-avatar">${_initials(name)}</div>
        <span class="rb-assigned-name">${_escapeHtml(name)}</span>
        <button class="rb-btn rb-btn-ghost rb-btn-sm" onclick="window.rbRemoveStaff(${id}, '${uidJs}')">Remove</button>
      </div>`;
    }).join('')}`;
}

function _renderStaffList(filter) {
  if (!_activeCell) return;
  const shift       = _activeShift();
  const assignedIds = new Set((shift?.staff || []).filter(st => !_isStaffCancelled(st)).map(st => Number(_staffId(st))));
  const filtered    = _allStaff.filter(s => !assignedIds.has(Number(s.id)) && s.name.toLowerCase().includes(filter.toLowerCase()));
  const el          = document.getElementById('rb-staff-list-scroll');
  if (!el) return;

  if (!filtered.length) {
    const msg = _allStaff.length && _allStaff.every(s => assignedIds.has(Number(s.id)))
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

async function _assignStaffIdsToShift(shift, ids) {
  if (shift.kind === 'oneoff') {
    await assignStaff(shift.liveShiftId, ids);
    ids.forEach(id => _clearStaffLocallyRemoved(shift.uid, id));
    return { okCount: ids.length, failedCount: 0 };
  }
  const assignFn = _isPublished() ? assignStaffToRotaShiftPublished : assignStaffToRotaShift;
  const results = await Promise.allSettled(ids.map(id => assignFn(shift.rotaShiftId, id)));
  const failedCount = results.filter(r => r.status === 'rejected').length;
  const okCount = ids.length - failedCount;
  results.forEach((res, i) => { if (res.status === 'fulfilled') _clearStaffLocallyRemoved(shift.uid, ids[i]); });
  return { okCount, failedCount };
}

window.rbSubmitAssignStaff = async function() {
  const shift = _activeShift();
  if (!shift) return;
  const ids = [..._pendingAssignIds];
  if (!ids.length) return;

  const btn = document.getElementById('rb-assign-submit-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Assigning…'; }

  try {
    const { okCount, failedCount } = await _assignStaffIdsToShift(shift, ids);
    _pendingAssignIds.clear();
    if (window.showToast) {
      if (failedCount === 0)  window.showToast(`${okCount} staff assigned ✓`);
      else if (okCount === 0) window.showToast(`Failed to assign ${failedCount} staff`);
      else                    window.showToast(`${okCount} assigned, ${failedCount} failed`);
    }
    await _refreshCurrentWeek({ keepPanel: true });
  } catch (e) {
    if (window.showToast) window.showToast('Failed to assign — ' + (e.message || ''));
    _updateAssignSubmitBtn();
  }
};

window.rbRemoveStaff = function(userId, uid = null) {
  const targetUid = uid ?? _activeCell?.uid;
  const found = _findShiftByUid(targetUid);
  if (!found) return;
  const { shift } = found;

  const staffEntry  = (shift.staff || []).find(st => Number(_staffId(st)) === Number(userId));
  const staffMember = _allStaff.find(s => Number(s.id) === Number(userId));
  const name = staffMember?.name || (staffEntry ? _staffName(staffEntry) : null) || 'this person';
  const isLive = shift.kind === 'oneoff' || _isPublished();

  showConfirm({
    title: isLive ? 'Cancel assignment?' : 'Remove from shift?',
    message: isLive
      ? `${name}'s assignment to this shift will be cancelled.`
      : `${name} will be unassigned from this shift.`,
    confirmLabel: isLive ? 'Cancel assignment' : 'Remove',
    variant: 'danger',
    onConfirm: async () => {
      try {
        if (shift.kind === 'oneoff') {
          await unassignStaff(shift.liveShiftId, userId);
        } else if (_isPublished()) {
          await cancelStaffFromRotaShiftPublished(shift.rotaShiftId, userId);
        } else {
          await unassignStaffFromRotaShift(shift.rotaShiftId, userId);
        }
        _markStaffLocallyRemoved(shift.uid, userId);
        if (window.showToast) window.showToast(isLive ? `${name.split(' ')[0]}'s assignment cancelled` : `${name.split(' ')[0]} removed`);
        await _refreshCurrentWeek({ keepPanel: true, keepModal: true });
      } catch (e) {
        if (window.showToast) window.showToast(`Failed to ${isLive ? 'cancel' : 'remove'} — ` + (e.message || ''));
      }
    },
  });
};

// ── UNIFIED SHIFT DETAIL MODAL (WITH LIVE CLOCK-IN / CLOCK-OUT) ───
function _detailShift() {
  if (!_detailUid) return null;
  return _findShiftByUid(_detailUid, _detailLocId)?.shift || null;
}

window.rbOpenShiftDetail = function(uid, locId) {
  const found = _findShiftByUid(uid, locId);
  if (!found) return;
  const shift = found.shift;

  _detailUid        = shift.uid;
  _detailLocId      = found.locId;
  _detailPendingIds = new Set();

  const loc = _locations.find(l => String(l.id) === String(found.locId));
  const titleEl = document.getElementById('modal-shift-detail-title');
  if (titleEl) titleEl.textContent = loc ? loc.name : 'Shift details';

  const sourceBadge = document.getElementById('sd-source-badge');
  if (sourceBadge) {
    sourceBadge.style.display = '';
    if (shift.isRecurring) {
      sourceBadge.textContent = 'Recurring shift';
      sourceBadge.className = 'pill pill-green';
    } else {
      sourceBadge.textContent = 'One-off shift';
      sourceBadge.className = 'pill pill-blue';
    }
  }

  const statusBadge = document.getElementById('sd-status-badge');
  if (statusBadge) {
    const shStatus = _deriveShiftStatus(shift);
    const labelMap = {
      upcoming:  { label: 'Upcoming',  cls: 'pill-green' },
      ongoing:   { label: 'Ongoing',   cls: 'pill-amber' },
      completed: { label: 'Completed', cls: 'pill-gray'  },
      cancelled: { label: 'Cancelled', cls: 'pill-red'   },
    };
    const cfg = labelMap[shStatus] || labelMap.upcoming;
    statusBadge.textContent = cfg.label;
    statusBadge.className   = `pill ${cfg.cls}`;
    statusBadge.style.display = '';
  }

  const nameEl = document.getElementById('sd-loc-name');
  if (nameEl) {
    const bits = [loc?.company, loc?.name, loc?.postcode].filter(Boolean);
    nameEl.textContent = bits.join(' · ') || 'Location';
  }

  const startEl = document.getElementById('sd-start');
  const endEl   = document.getElementById('sd-end');
  if (startEl) startEl.value = `${_isoToDateStr(shift.startIso)}T${shift.start}`;
  if (endEl)   endEl.value   = `${_isoToDateStr(shift.endIso)}T${shift.end}`;

  const descEl = document.getElementById('sd-desc');
  if (descEl) descEl.value = shift.description || '';

  const cancelled = _isCancelled(shift.shiftStatus);
  const editable  = !cancelled;

  const timeEditEl = document.getElementById('sd-time-edit');
  const timeViewEl = document.getElementById('sd-time-view');
  if (timeEditEl) timeEditEl.style.display = editable ? '' : 'none';
  if (timeViewEl) {
    timeViewEl.style.display = editable ? 'none' : 'block';
    const dStr = shift.startIso ? _fmtDayDate(new Date(_isoToDateStr(shift.startIso) + 'T00:00:00')) : '';
    timeViewEl.textContent = `${dStr ? dStr + ' · ' : ''}${_fmt24h(shift.start)} → ${_fmt24h(shift.end)}`;
  }

  const descViewEl = document.getElementById('sd-desc-view');
  if (descEl) descEl.style.display = editable ? '' : 'none';
  if (descViewEl) {
    descViewEl.style.display = editable ? 'none' : 'block';
    descViewEl.textContent = shift.description || '—';
  }

  const recGroupEl = document.getElementById('sd-recurrence-group');
  const recSelectEl = document.getElementById('sd-is-recurring');
  if (recSelectEl) {
    recSelectEl.value = shift.isRecurring ? 'true' : 'false';
    recSelectEl.disabled = !editable;
  }
  if (recGroupEl) {
    recGroupEl.style.display = shift.kind === 'oneoff' ? '' : 'none';
  }

  const saveBtn = document.getElementById('sd-save-btn');
  if (saveBtn) { saveBtn.style.display = editable ? '' : 'none'; saveBtn.disabled = false; }

  const cancelBtn = document.getElementById('sd-cancel-shift-btn');
  if (cancelBtn) {
    cancelBtn.style.display = !cancelled ? '' : 'none';
    cancelBtn.textContent = (shift.kind === 'oneoff' || _isPublished()) ? 'Cancel shift' : 'Remove shift';
  }

  const staffManageEl = document.getElementById('sd-staff-manage');
  if (staffManageEl) staffManageEl.style.display = !cancelled ? '' : 'none';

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
      .then(() => { if (_detailUid === shift.uid) _renderDetailStaffList(''); })
      .catch(e => {
        if (_detailUid === shift.uid && listEl) {
          listEl.innerHTML = `<div style="padding:1rem;text-align:center;color:var(--red);font-size:13px">Failed to load staff — ${e.message}</div>`;
        }
      });
  } else {
    _renderDetailStaffList('');
  }
};

window.rbDetailCancelShift = function() {
  if (_detailUid) window.rbDeleteShift(_detailUid);
};

window.rbSaveShiftDetail = async function() {
  const shift = _detailShift();
  if (!shift) return;

  const desc      = document.getElementById('sd-desc')?.value.trim() || '';
  const startVal  = document.getElementById('sd-start')?.value;
  const endVal    = document.getElementById('sd-end')?.value;
  const startDate = startVal ? parseUKDate(startVal) : null;
  const endDate   = endVal ? parseUKDate(endVal) : null;
  const startIso  = startDate ? startDate.toISOString() : undefined;
  const endIso    = endDate ? endDate.toISOString() : undefined;

  const recVal    = document.getElementById('sd-is-recurring')?.value;
  const isRecurring = recVal === 'true';

  const btn = document.getElementById('sd-save-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Saving…'; }

  try {
    if (shift.kind === 'oneoff') {
      await editShift(shift.liveShiftId, { description: desc, start: startIso, end: endIso, is_recurring: isRecurring });
    } else if (_isPublished()) {
      await editRotaShiftPublished(shift.rotaShiftId, { description: desc, start: startIso, end: endIso });
      _rememberShiftDesc(shift.rotaShiftId, desc);
    } else {
      await editRotaShift(shift.rotaShiftId, { description: desc, start: startIso, end: endIso });
      _rememberShiftDesc(shift.rotaShiftId, desc);
    }
    if (window.showToast) window.showToast('Shift details saved ✓');
    await _refreshCurrentWeek({ keepModal: true });
  } catch (e) {
    if (window.showToast) window.showToast('Failed to save — ' + (e.message || ''));
  } finally {
    if (btn) { btn.disabled = false; btn.textContent = 'Save changes'; }
  }
};

window.rbDetailClockAction = async function(action, assignId, userId) {
  const shift = _detailShift();
  if (!shift || !assignId || !userId) return;
  const lat = parseFloat(shift.latitude) || 0;
  const lon = parseFloat(shift.longitude) || 0;

  try {
    if (action === 'in') await clockInJSON(assignId, userId, lat, lon);
    else                 await clockOutJSON(assignId, userId, lat, lon);
    if (window.showToast) window.showToast(action === 'in' ? 'Clocked in ✓' : 'Clocked out ✓');
    await _refreshCurrentWeek({ keepModal: true });
  } catch (e) {
    if (window.showToast) window.showToast(`Clock ${action} failed — ` + (e.message || ''));
  }
};

function _toLocalInputValue(iso) {
  if (!iso) return '';
  const dStr = _isoToDateStr(iso);
  const tStr = _isoToHHMM(iso);
  return (dStr && tStr) ? `${dStr}T${tStr}` : '';
}

window.rbDetailFillShiftTimes = function(assignId) {
  const shift = _detailShift();
  if (!shift) return;
  const inEl  = document.getElementById(`sd-att-in-${assignId}`);
  const outEl = document.getElementById(`sd-att-out-${assignId}`);
  if (inEl)  inEl.value  = `${_isoToDateStr(shift.startIso)}T${shift.start}`;
  if (outEl) outEl.value = `${_isoToDateStr(shift.endIso)}T${shift.end}`;
};

window.rbDetailSaveAttendance = async function(assignId) {
  const shift = _detailShift();
  if (!shift || !assignId) return;
  const inVal  = document.getElementById(`sd-att-in-${assignId}`)?.value?.trim() || '';
  const outVal = document.getElementById(`sd-att-out-${assignId}`)?.value?.trim() || '';

  if (outVal && !inVal) {
    if (window.showToast) window.showToast('Please enter a clock-in time before clock-out');
    return;
  }

  const inDt  = inVal ? parseUKDate(inVal) : null;
  const outDt = outVal ? parseUKDate(outVal) : null;
  if (inVal && !inDt) {
    if (window.showToast) window.showToast('Invalid clock-in date/time');
    return;
  }
  if (outVal && !outDt) {
    if (window.showToast) window.showToast('Invalid clock-out date/time');
    return;
  }
  if (inDt && outDt && outDt < inDt) {
    if (window.showToast) window.showToast('Clock-out cannot be earlier than clock-in');
    return;
  }

  const btn = document.getElementById(`sd-att-save-${assignId}`);
  if (btn) { btn.disabled = true; btn.textContent = 'Saving…'; }
  try {
    await setAdminAttendance(assignId, inDt ? inDt.toISOString() : null, outDt ? outDt.toISOString() : null);
    if (window.showToast) window.showToast('Attendance times saved ✓');
    await _refreshCurrentWeek({ keepModal: true });
  } catch (e) {
    if (window.showToast) window.showToast('Failed to save times — ' + (e.message || ''));
  } finally {
    if (btn) { btn.disabled = false; btn.textContent = 'Save times'; }
  }
};

window.rbDetailClearAttendance = async function(assignId) {
  if (!assignId) return;
  try {
    await setAdminAttendance(assignId, null, null);
    if (window.showToast) window.showToast('Attendance cleared ✓');
    await _refreshCurrentWeek({ keepModal: true });
  } catch (e) {
    if (window.showToast) window.showToast('Failed to clear times — ' + (e.message || ''));
  }
};

function _renderDetailAssigned() {
  const shift = _detailShift();
  const el = document.getElementById('sd-assigned-list');
  if (!el || !shift) return;
  const assigned  = shift.staff || [];
  const cancelled = _isCancelled(shift.shiftStatus);
  const uidJs     = _escapeJsStr(shift.uid);

  if (!assigned.length) {
    el.innerHTML = `<div style="font-size:12.5px;color:var(--text-3);padding:8px 0">No one assigned yet</div>`;
    return;
  }

  el.innerHTML = assigned.map(st => {
    const id             = Number(_staffId(st));
    const name           = _staffName(st);
    const staffCancelled = cancelled || _isStaffCancelled(st);
    const derived        = _deriveStaffStatus(st, shift);
    const isLive         = !!shift.liveShiftId && !staffCancelled;
    const assignId       = st.assignmentId ? Number(st.assignmentId) : null;

    const clockInBtn = (isLive && assignId && !st.clockIn)
      ? `<button type="button" class="btn btn-sm" onclick="window.rbDetailClockAction('in', ${assignId}, ${id})" title="Clock in using current time">Clock in now</button>`
      : '';
    const clockOutBtn = (isLive && assignId && st.clockIn && !st.clockOut)
      ? `<button type="button" class="btn btn-sm" onclick="window.rbDetailClockAction('out', ${assignId}, ${id})" title="Clock out using current time">Clock out now</button>`
      : '';
    const clearBtn = (isLive && assignId && (st.clockIn || st.clockOut))
      ? `<button type="button" class="btn btn-sm" onclick="window.rbDetailClearAttendance(${assignId})" title="Clear clock-in and clock-out times">Clear</button>`
      : '';
    const removeBtn = !staffCancelled
      ? `<button type="button" class="btn btn-sm btn-danger" onclick="window.rbRemoveStaff(${id}, '${uidJs}')">Remove</button>`
      : '';

    const attEditorHtml = (isLive && assignId)
      ? `<div class="sd-attendance-edit">
          <div class="sd-att-grid">
            <label class="sd-att-field">
              <span>Clock in</span>
              <input type="datetime-local" id="sd-att-in-${assignId}" class="sd-att-input" value="${_toLocalInputValue(st.clockIn)}">
            </label>
            <label class="sd-att-field">
              <span>Clock out</span>
              <input type="datetime-local" id="sd-att-out-${assignId}" class="sd-att-input" value="${_toLocalInputValue(st.clockOut)}">
            </label>
          </div>
          <div class="sd-att-row-actions">
            <button type="button" class="btn btn-sm btn-primary" id="sd-att-save-${assignId}" onclick="window.rbDetailSaveAttendance(${assignId})">Save times</button>
            <button type="button" class="btn btn-sm" onclick="window.rbDetailFillShiftTimes(${assignId})" title="Fill with scheduled shift start and end times">Use shift</button>
            ${clearBtn}
          </div>
        </div>`
      : (shift.liveShiftId
          ? `<div class="sd-staff-card-times">
              <span>In: <strong>${_fmtClockIso(st.clockIn)}</strong></span>
              <span>Out: <strong>${_fmtClockIso(st.clockOut)}</strong></span>
            </div>`
          : '');

    return `
      <div class="sd-staff-card">
        <div class="sd-staff-card-top">
          <button type="button" class="rb-staff-link sd-staff-card-name" onclick="window.openStaffAccount(${id})" title="Open staff account">${_escapeHtml(name)}</button>
          ${pill(derived)}
        </div>
        ${attEditorHtml}
        ${(clockInBtn || clockOutBtn || removeBtn) ? `<div class="sd-staff-card-actions">${clockInBtn}${clockOutBtn}${removeBtn}</div>` : ''}
      </div>`;
  }).join('');
}

function _renderDetailStaffList(filter) {
  const shift       = _detailShift();
  if (!shift || _isCancelled(shift.shiftStatus)) return;
  const assignedIds = new Set((shift.staff || []).filter(st => !_isStaffCancelled(st)).map(st => Number(_staffId(st))));
  const filtered    = _allStaff.filter(s => !assignedIds.has(Number(s.id)) && s.name.toLowerCase().includes(filter.toLowerCase()));
  const el          = document.getElementById('sd-staff-list');
  if (!el) return;

  if (!filtered.length) {
    const msg = _allStaff.length && _allStaff.every(s => assignedIds.has(Number(s.id)))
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
  if (_isCancelled(_detailShift()?.shiftStatus)) return;
  if (_detailPendingIds.has(userId)) _detailPendingIds.delete(userId);
  else _detailPendingIds.add(userId);
  _renderDetailStaffList(document.getElementById('sd-staff-search')?.value || '');
};

window.rbDetailSubmitAssign = async function() {
  const shift = _detailShift();
  if (!shift || _isCancelled(shift.shiftStatus)) return;
  const ids = [..._detailPendingIds];
  if (!ids.length) return;

  const btn = document.getElementById('sd-assign-btn');
  if (btn) { btn.disabled = true; btn.textContent = 'Assigning…'; }

  try {
    const { okCount, failedCount } = await _assignStaffIdsToShift(shift, ids);
    _detailPendingIds.clear();
    if (window.showToast) {
      if (failedCount === 0)  window.showToast(`${okCount} staff assigned ✓`);
      else if (okCount === 0) window.showToast(`Failed to assign ${failedCount} staff`);
      else                    window.showToast(`${okCount} assigned, ${failedCount} failed`);
    }
    await _refreshCurrentWeek({ keepModal: true });
  } catch (e) {
    if (window.showToast) window.showToast('Failed to assign — ' + (e.message || ''));
    _updateDetailAssignBtn();
  }
};

// ── EXPORT TO EXCEL (PUBLISHED ROTA, UNIFORM STYLING) ─────────────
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
    (a.company || 'Other').localeCompare(b.company || 'Other') || a.name.localeCompare(b.name)
  );
  locs.forEach(loc => {
    (_rota[loc.id] || []).forEach(s => {
      if (_isCancelled(s.shiftStatus)) return;
      const dayIdx = new Date(_isoToDateStr(s.startIso) + 'T00:00:00').getDay();
      const mondayIdx = dayIdx === 0 ? 6 : dayIdx - 1;
      (s.staff || []).forEach(st => {
        if (_isStaffCancelled(st)) return;
        rows.push({
          company: loc.company || 'Other',
          locName: `${loc.company || 'Other'} — ${loc.name}`,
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
    const { weekStart } = _activeWeekBounds();
    a.download = `rota_${weekStart}.xlsx`;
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
