import { API_BASE, API }                                        from './config.js';
import { initCharts }                                          from './charts.js';
import { renderDashboard }                                      from './pages/dashboard.js';
import { showNavLoader, hideNavLoader }                        from './loader.js';
import { createUser, createUserManual, downloadDocument,
         fetchStaffPage }                      from './api/staff-api.js';
import { openModal, closeModal, parseUKDate, convertLocalToUKISO }                   from './utils.js';
import { renderShifts, refreshCurrentShifts } from './pages/shifts.js';
import { openShiftDetail, closeShiftDetail,
         clockInOutStaff, unassignStaffFromShift,
         cancelEntireShift }                   from './staff/shift-detail.js';
import { renderAttendance, filterAttendance,
         filterAttendanceStatus }             from './pages/attendance.js';
import { initAssignmentsPage, openAssignmentDetail, closeAssignmentDetail,
         doClockIn, doClockOut,
         quickClockIn, quickClockOut }       from './pages/assignments.js';
import { renderLocations, prependLocation, updateLocationInList } from './pages/locations.js';
import { createLocation, editLocation, lookupPostcode,
         fetchLocations, searchLocations }                              from './api/locations-api.js';
import { createShift, assignStaff,
         fetchShiftDetail,
         editShift }                                  from './api/shifts-api.js';
import { renderNotifications, updateNotifBadge,
         prependNotification }                   from './pages/notifications.js';
import { fetchNotifications, sendNotification,
         getWsUrl }                           from './api/notifications-api.js';
import { fetchUsersByName }                   from './api/staff-api.js';
import { renderPerformance,
         loadPerformanceYear }               from './pages/performance.js';
import { initStaffPage, clearSearch,
         exportAllStaff }                      from './staff/staff-list.js';
import { showStaffList, openStaffDetail }      from './staff/staff-detail.js';
import { approveStaff, rejectStaff, approveField, rejectField } from './staff/staff-review.js';
import { openSuspendModal, confirmSuspend,
         openCloseModal,   confirmClose,
         openReinstateModal, confirmReinstate,
         openActivateModal, confirmActivate,
         openEditStaffModal, saveEditStaff }                   from './staff/staff-detail.js';
import { isLoggedIn, loginAsync, logout, getSession } from './auth.js';
import { setForceLogoutHandler,
         getAccessToken, getRefreshToken, setTokens } from './api/client.js';
import { closeSuccessModal, showConfirm, showSuccess } from './ui.js';
import { getSkeleton }                        from './skeletons.js';
import { animateEntrance, animateCounters,
         lazyLoadImages, triggerPageTransition,
         addRippleEffect }                    from './animations.js';
import { renderRotaPage }                     from './pages/rota.js';

/* ── Shift modal — cached locations ───────────────────────────── */
let _shiftLocations = [];

/* ── Edit-shift modal state ───────────────────────────────────── */
let _editShiftId   = null;
let _editShiftData = null;

/* ── Assign-staff modal state ─────────────────────────────────── */
let _assignShiftId      = null;
let _assignShiftName    = '';
let _selectedAssignIds  = new Set();   // persists across page turns
let _assignPage         = 1;
let _assignPageSize     = 20;
let _assignAllItems     = [];          // all unassigned staff (all pages fetched upfront)
let _assignFiltered     = [];          // subset after client-side search

/* ── Expose to inline onclick handlers in fetched HTML ────────── */
window.navigate                = navigate;
window.refreshDashboard        = renderDashboard;
window.clearSearch             = clearSearch;
window.closeModal              = closeModal;
window.exportAllStaff          = exportAllStaff;
window.filterAttendanceStatus  = filterAttendanceStatus;
window.loadPerformanceYear     = loadPerformanceYear;
window.showToast               = showToast;

/* Wrap openModal so the create-shift modal auto-loads locations */
window.openModal = function (id) {
  openModal(id);
  if (id === 'modal-add-shift') window.onShiftLocationOpen?.();
};
window.showStaffList    = showStaffList;
window.approveStaff     = approveStaff;
window.rejectStaff      = rejectStaff;
window.approveField     = approveField;
window.rejectField      = rejectField;
window.openSuspendModal   = openSuspendModal;
window.confirmSuspend     = confirmSuspend;
window.openCloseModal     = openCloseModal;
window.confirmClose       = confirmClose;
window.openReinstateModal  = openReinstateModal;
window.confirmReinstate    = confirmReinstate;
window.openActivateModal   = openActivateModal;
window.confirmActivate     = confirmActivate;
window.openEditStaffModal  = openEditStaffModal;
window.handleEditStaff     = saveEditStaff;

/* ── Modal submit handlers ────────────────────────────────────── */
let inviteRequestId = 0;

window.handleInviteStaff = async function () {
  const requestId = ++inviteRequestId;
  const emailEl  = document.getElementById('invite-email-input');
  const errorEl  = document.getElementById('invite-email-error');
  const sendBtn  = document.getElementById('invite-send-btn');
  const email    = emailEl?.value.trim();

  errorEl.style.display = 'none';
  if (!email) {
    errorEl.textContent   = 'Please enter an email address.';
    errorEl.style.display = 'block';
    emailEl.focus();
    return;
  }

  sendBtn.textContent = 'Sending…';
  sendBtn.disabled    = true;
  document.getElementById('invite-manual-btn').disabled = true;

  try {
    const data = await createUser(email);
    if (requestId !== inviteRequestId ||
        !document.getElementById('modal-add-staff').classList.contains('open')) return;

    /* populate result view */
    document.getElementById('invite-result-email').textContent    = email;
    document.getElementById('invite-result-heading').textContent = 'Invitation submitted';
    document.getElementById('invite-result-description').textContent =
      'The mail server accepted the invitation. Delivery to their inbox is not confirmed; ask them to check their spam folder if needed.';
    document.getElementById('invite-manual-credentials').style.display = 'none';
    document.getElementById('invite-form-view').style.display   = 'none';
    document.getElementById('invite-result-view').style.display = 'block';
    document.getElementById('invite-modal-title').textContent   = 'Invitation submitted';
  } catch (e) {
    if (requestId !== inviteRequestId) return;
    errorEl.textContent   = e.message || 'Failed to create account. Please try again.';
    errorEl.style.display = 'block';
  } finally {
    if (requestId === inviteRequestId) {
      sendBtn.textContent = 'Send invite';
      sendBtn.disabled    = false;
      document.getElementById('invite-manual-btn').disabled = false;
    }
  }
};

window.handleManualInvite = async function () {
  const requestId = ++inviteRequestId;
  const emailEl = document.getElementById('invite-email-input');
  const errorEl = document.getElementById('invite-email-error');
  const manualBtn = document.getElementById('invite-manual-btn');
  const email = emailEl?.value.trim();

  errorEl.style.display = 'none';
  if (!email || !emailEl.checkValidity()) {
    errorEl.textContent = 'Please enter a valid email address.';
    errorEl.style.display = 'block';
    emailEl.focus();
    return;
  }

  manualBtn.textContent = 'Creating…';
  manualBtn.disabled = true;
  document.getElementById('invite-send-btn').disabled = true;

  try {
    const data = await createUserManual(email);
    if (requestId !== inviteRequestId ||
        !document.getElementById('modal-add-staff').classList.contains('open')) return;

    document.getElementById('invite-result-email').textContent = data.email;
    document.getElementById('invite-result-staff-id').textContent = data.staff_id;
    document.getElementById('invite-result-password').textContent = data.temporary_password;
    document.getElementById('invite-result-heading').textContent = 'Manual invite ready';
    document.getElementById('invite-result-description').textContent =
      'This method sends no email. A previously delayed invitation may contain an old password; share this one privately.';
    document.getElementById('invite-manual-credentials').style.display = 'block';
    document.getElementById('invite-form-view').style.display = 'none';
    document.getElementById('invite-result-view').style.display = 'block';
    document.getElementById('invite-modal-title').textContent = 'Manual invite ready';
  } catch (e) {
    if (requestId !== inviteRequestId) return;
    errorEl.textContent = e.message || 'Failed to create the manual invite.';
    errorEl.style.display = 'block';
  } finally {
    if (requestId === inviteRequestId) {
      manualBtn.textContent = 'Create without email';
      manualBtn.disabled = false;
      document.getElementById('invite-send-btn').disabled = false;
    }
  }
};

window.closeInviteModal = function () {
  inviteRequestId += 1;
  document.getElementById('invite-result-password').textContent = '';
  document.getElementById('invite-result-staff-id').textContent = '';
  document.getElementById('invite-send-btn').textContent = 'Send invite';
  document.getElementById('invite-send-btn').disabled = false;
  document.getElementById('invite-manual-btn').textContent = 'Create without email';
  document.getElementById('invite-manual-btn').disabled = false;
  closeModal('modal-add-staff');
  /* reset modal back to form view for next use */
  setTimeout(() => {
    document.getElementById('invite-form-view').style.display   = 'block';
    document.getElementById('invite-result-view').style.display = 'none';
    document.getElementById('invite-modal-title').textContent   = 'Invite staff member';
    document.getElementById('invite-result-heading').textContent = 'Invitation submitted';
    document.getElementById('invite-result-description').textContent =
      'The mail server accepted the invitation. Delivery to their inbox is not confirmed; ask them to check their spam folder if needed.';
    document.getElementById('invite-manual-credentials').style.display = 'none';
    const emailEl = document.getElementById('invite-email-input');
    if (emailEl) emailEl.value = '';
    const errorEl = document.getElementById('invite-email-error');
    if (errorEl) errorEl.style.display = 'none';
  }, 300);
};

/* ── Create-shift modal helpers ───────────────────────────────── */

/* Called automatically when the modal opens */
window.onShiftLocationOpen = function () {
  const hiddenInput = document.getElementById('shift-location-select');
  const errEl  = document.getElementById('create-shift-error');
  if (!hiddenInput) return;

  const dateInput = document.getElementById('shift-start-date');
  if (dateInput && !dateInput.value) {
    const today = new Date();
    dateInput.value = `${today.getFullYear()}-${String(today.getMonth()+1).padStart(2,'0')}-${String(today.getDate()).padStart(2,'0')}`;
  }
  document.getElementById('shift-description')?.value !== undefined &&
    (document.getElementById('shift-description').value = '');
  if (errEl) errEl.style.display = 'none';
  const preview = document.getElementById('shift-location-preview');
  if (preview) preview.style.display = 'none';

  window.clearModalShiftLocation();
};

let _modalLocSearchTimer = null;

window.onModalLocationSearchInput = function (val) {
  const query = (val || '').trim();
  const resultsEl = document.getElementById('modal-shift-loc-results');
  if (!resultsEl) return;

  if (_modalLocSearchTimer) clearTimeout(_modalLocSearchTimer);

  if (query.length < 3) {
    resultsEl.style.display = 'block';
    resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:var(--text-3)">Type at least 3 letters to search…</div>`;
    return;
  }

  resultsEl.style.display = 'block';
  resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:var(--text-3)">Searching venues…</div>`;

  _modalLocSearchTimer = setTimeout(async () => {
    try {
      const items = await searchLocations(query);
      if (!items || items.length === 0) {
        resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:var(--text-3)">No venues found matching "${query}"</div>`;
        return;
      }
      resultsEl.innerHTML = items.map(loc => {
        const name = loc.place_name || `Location ${loc.id}`;
        const sub = [loc.company, loc.address, loc.postcode].filter(Boolean).join(' · ');
        return `
          <div class="rb-loc-search-item" onclick="window.selectModalShiftLocation('${loc.id}', '${(name||'').replace(/'/g, "\\'")}')">
            <div style="font-weight:600;font-size:13.5px;color:var(--text)">${name}</div>
            ${sub ? `<div style="font-size:12px;color:var(--text-3);margin-top:2px">${sub}</div>` : ''}
          </div>
        `;
      }).join('');
    } catch {
      resultsEl.innerHTML = `<div style="padding:10px 12px;font-size:13px;color:var(--red)">Error searching venues</div>`;
    }
  }, 250);
};

window.selectModalShiftLocation = function (id, name) {
  const hiddenInput = document.getElementById('shift-location-select');
  const selectedBox = document.getElementById('modal-shift-loc-selected');
  const selectedName = document.getElementById('modal-shift-loc-selected-name');
  const searchWrap = document.getElementById('modal-shift-loc-search-wrap');
  const resultsEl = document.getElementById('modal-shift-loc-results');

  if (hiddenInput) hiddenInput.value = id;
  if (selectedName) selectedName.textContent = name;
  if (selectedBox) selectedBox.style.display = 'flex';
  if (searchWrap) searchWrap.style.display = 'none';
  if (resultsEl) resultsEl.style.display = 'none';
};

window.clearModalShiftLocation = function () {
  const hiddenInput = document.getElementById('shift-location-select');
  const selectedBox = document.getElementById('modal-shift-loc-selected');
  const searchWrap = document.getElementById('modal-shift-loc-search-wrap');
  const searchInput = document.getElementById('modal-shift-loc-search');
  const resultsEl = document.getElementById('modal-shift-loc-results');

  if (hiddenInput) hiddenInput.value = '';
  if (selectedBox) selectedBox.style.display = 'none';
  if (searchWrap) searchWrap.style.display = 'block';
  if (searchInput) {
    searchInput.value = '';
  }
  if (resultsEl) {
    resultsEl.style.display = 'none';
    resultsEl.innerHTML = '';
  }
};

/* Create shift — real API */
window.handleCreateShift = async function () {
  const btn   = document.getElementById('create-shift-btn');
  const errEl = document.getElementById('create-shift-error');

  const locationId  = parseInt(document.getElementById('shift-location-select')?.value || '0');
  const startDate   = document.getElementById('shift-start-date')?.value?.trim()  || '';
  const startTime   = document.getElementById('shift-start-time')?.value?.trim()  || '';
  const endDate     = document.getElementById('shift-end-date')?.value?.trim()    || '';
  const endTime     = document.getElementById('shift-end-time')?.value?.trim()    || '';
  const description = document.getElementById('shift-description')?.value?.trim() || '';

  const showErr = msg => {
    if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; }
  };

  if (!locationId) { showErr('Please select a venue.'); return; }
  if (!startDate)  { showErr('Please select a start date.'); return; }
  if (!startTime)  { showErr('Please enter a start time.'); return; }
  if (!endDate)    { showErr('Please select an end date.'); return; }
  if (!endTime)    { showErr('Please enter an end time.'); return; }

  const loc = _shiftLocations.find(l => l.id === locationId);
  if (!loc) { showErr('Selected venue not found — please reopen the modal and try again.'); return; }

  const start = convertLocalToUKISO(startDate, startTime);
  const end   = convertLocalToUKISO(endDate, endTime);

  const session = getSession();

  /* loc.picture is normalised to a full display URL — strip the API_BASE
     prefix so the API receives the raw "uploads/…" path it expects */
  const picture = loc.picture ? loc.picture.replace(`${API_BASE}/`, '') : null;

  const payload = {
    place_name:      loc.place_name,
    address:         loc.address    || '',
    postcode:        loc.postcode   || '',
    company:         loc.company    || '',
    latitude:        String(loc.latitude  ?? ''),
    longitude:       String(loc.longitude ?? ''),
    date:            startDate,
    start,
    end,
    created_by:      session?.user_id,
    description,
    ...(picture ? { picture } : {}),
  };

  if (errEl) errEl.style.display = 'none';
  if (btn)   { btn.textContent = 'Creating…'; btn.disabled = true; }

  try {
    await createShift(payload);
    closeModal('modal-add-shift');
    showSuccess('Shift created', `${loc.place_name} on ${startDate} has been created.`, 'success');
    refreshCurrentShifts();
  } catch (e) {
    showErr(e.message || 'Failed to create shift. Please try again.');
  } finally {
    if (btn) { btn.textContent = 'Create shift'; btn.disabled = false; }
  }
};

/* ════════════════════════════════════════════════════════════════
   CREATE-SHIFT — in-page view (mirrors modal-add-shift)
   Shares _shiftLocations and the createShift API with the modal.
═══════════════════════════════════════════════════════════════════ */
function showShiftCreateView() {
  const list   = document.getElementById('shifts-list-view');
  const detail = document.getElementById('shift-detail-view');
  const create = document.getElementById('shift-create-view');
  if (list)   list.style.display   = 'none';
  if (detail) detail.style.display = 'none';
  if (create) create.style.display = 'block';
}

function showShiftListView() {
  const list   = document.getElementById('shifts-list-view');
  const detail = document.getElementById('shift-detail-view');
  const create = document.getElementById('shift-create-view');
  if (create) create.style.display = 'none';
  if (detail) detail.style.display = 'none';
  if (list)   list.style.display   = '';
}

/* Open the create view + load venues into the select */
window.openShiftCreate = async function () {
  showShiftCreateView();
  document.getElementById('content')?.scrollTo({ top: 0 });

  const select  = document.getElementById('sc-location-select');
  const errEl   = document.getElementById('sc-create-error');
  const preview = document.getElementById('sc-location-preview');

  /* reset form fields — default start date to today */
  const startDate = document.getElementById('sc-start-date');
  if (startDate) {
    const today = new Date();
    startDate.value = `${today.getFullYear()}-${String(today.getMonth()+1).padStart(2,'0')}-${String(today.getDate()).padStart(2,'0')}`;
  }
  ['sc-start-time','sc-end-date','sc-end-time','sc-description'].forEach(id => {
    const el = document.getElementById(id); if (el) el.value = '';
  });
  if (errEl)   errEl.style.display   = 'none';
  if (preview) preview.style.display = 'none';
  if (!select) return;

  select.innerHTML = '<option value="">Loading venues…</option>';
  select.disabled  = true;

  try {
    _shiftLocations = await fetchLocations();
    select.disabled = false;

    if (!_shiftLocations.length) {
      select.innerHTML = '<option value="">No venues found — add one in Locations first</option>';
      return;
    }

    select.innerHTML =
      '<option value="">Select a venue…</option>' +
      _shiftLocations.map(l =>
        `<option value="${l.id}">${l.place_name}${l.company ? ' · ' + l.company : ''}</option>`
      ).join('');
  } catch {
    select.innerHTML = '<option value="">Failed to load venues</option>';
    select.disabled  = false;
  }
};

window.closeShiftCreate = function () {
  showShiftListView();
};

/* Venue dropdown change — render the preview box */
window.onShiftCreateLocationChange = function () {
  const select  = document.getElementById('sc-location-select');
  const preview = document.getElementById('sc-location-preview');
  const detail  = document.getElementById('sc-loc-detail');
  if (!select || !preview || !detail) return;

  const id = parseInt(select.value);
  if (!id) { preview.style.display = 'none'; return; }

  const loc = _shiftLocations.find(l => l.id === id);
  if (!loc) { preview.style.display = 'none'; return; }

  detail.innerHTML = `
    <div style="font-weight:600;color:var(--text);margin-bottom:6px">${loc.place_name}</div>
    <div style="display:grid;grid-template-columns:auto 1fr;gap:4px 12px;line-height:1.6;color:var(--text-2)">
      <span style="color:var(--text-3);font-weight:500">Company</span><span>${loc.company || '—'}</span>
      <span style="color:var(--text-3);font-weight:500">Address</span><span>${loc.address || '—'}</span>
      <span style="color:var(--text-3);font-weight:500">Postcode</span><span>${loc.postcode || '—'}</span>
    </div>`;
  preview.style.display = 'block';
};

/* Create shift from the page form — real API */
window.handleCreateShiftPage = async function () {
  const btn   = document.getElementById('sc-create-btn');
  const errEl = document.getElementById('sc-create-error');

  const locationId  = parseInt(document.getElementById('sc-location-select')?.value || '0');
  const startDate   = document.getElementById('sc-start-date')?.value?.trim()  || '';
  const startTime   = document.getElementById('sc-start-time')?.value?.trim()  || '';
  const endDate     = document.getElementById('sc-end-date')?.value?.trim()    || '';
  const endTime     = document.getElementById('sc-end-time')?.value?.trim()    || '';
  const description = document.getElementById('sc-description')?.value?.trim() || '';

  const showErr = msg => { if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; } };

  if (!locationId) { showErr('Please select a venue.'); return; }
  if (!startDate)  { showErr('Please select a start date.'); return; }
  if (!startTime)  { showErr('Please enter a start time.'); return; }
  if (!endDate)    { showErr('Please select an end date.'); return; }
  if (!endTime)    { showErr('Please enter an end time.'); return; }

  const loc = _shiftLocations.find(l => l.id === locationId);
  if (!loc) { showErr('Selected venue not found — please reopen the form and try again.'); return; }

  const start = convertLocalToUKISO(startDate, startTime);
  const end   = convertLocalToUKISO(endDate, endTime);

  const session = getSession();

  /* loc.picture is normalised to a full display URL — strip the API_BASE
     prefix so the API receives the raw "uploads/…" path it expects */
  const picture = loc.picture ? loc.picture.replace(`${API_BASE}/`, '') : null;

  const payload = {
    place_name:      loc.place_name,
    address:         loc.address    || '',
    postcode:        loc.postcode   || '',
    company:         loc.company    || '',
    latitude:        String(loc.latitude  ?? ''),
    longitude:       String(loc.longitude ?? ''),
    date:            startDate,
    start,
    end,
    created_by:      session?.user_id,
    description,
    ...(picture ? { picture } : {}),
  };

  if (errEl) errEl.style.display = 'none';
  if (btn)   { btn.textContent = 'Creating…'; btn.disabled = true; }

  try {
    await createShift(payload);
    showShiftListView();
    showSuccess('Shift created', `${loc.place_name} on ${startDate} has been created.`, 'success');
    refreshCurrentShifts();
  } catch (e) {
    showErr(e.message || 'Failed to create shift. Please try again.');
  } finally {
    if (btn) { btn.textContent = 'Create shift'; btn.disabled = false; }
  }
};

/* ── Shift detail panel ───────────────────────────────────────── */
window.openShiftDetail        = openShiftDetail;
window.closeShiftDetail       = closeShiftDetail;
window.clockInOutStaff        = clockInOutStaff;
window.unassignStaffFromShift = unassignStaffFromShift;
window.cancelEntireShift      = cancelEntireShift;

/* ── Assignment detail panel ──────────────────────────────────── */
window.openAssignmentDetail  = openAssignmentDetail;
window.closeAssignmentDetail = closeAssignmentDetail;
window.doClockIn             = doClockIn;
window.doClockOut            = doClockOut;
window.quickClockIn          = quickClockIn;
window.quickClockOut         = quickClockOut;
/* ── Edit shift modal ─────────────────────────────────────────── */

function _isoToTime(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  return d ? String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0') : '';
}

function _isoToDate(iso) {
  if (!iso) return '';
  const d = parseUKDate(iso);
  return d ? `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}` : '';
}

function _prefillEditShiftForm(shift) {
  const infoEl = document.getElementById('edit-shift-info-text');
  if (infoEl) {
    const d = parseUKDate(shift.start);
    const dateStr = d
      ? d.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric', timeZone: 'Europe/London' })
      : '—';
    infoEl.innerHTML = `<strong>${shift.place_name || 'Shift'}</strong>
      <span style="color:var(--text-3);margin-left:10px">${dateStr}</span>`;
  }

  const startDateEl = document.getElementById('edit-shift-start-date');
  const startTimeEl = document.getElementById('edit-shift-start-time');
  const endDateEl   = document.getElementById('edit-shift-end-date');
  const endTimeEl   = document.getElementById('edit-shift-end-time');
  const descEl      = document.getElementById('edit-shift-description');

  if (startDateEl) startDateEl.value = _isoToDate(shift.start);
  if (startTimeEl) startTimeEl.value = _isoToTime(shift.start);
  if (endDateEl)   endDateEl.value   = _isoToDate(shift.end);
  if (endTimeEl)   endTimeEl.value   = _isoToTime(shift.end);
  if (descEl)      descEl.value      = shift.description || '';

  const errEl = document.getElementById('edit-shift-error');
  if (errEl) errEl.style.display = 'none';
}

window.openEditShiftModal = async function (shiftId) {
  _editShiftId   = shiftId;
  _editShiftData = null;

  /* Show modal immediately with loading state */
  const infoEl = document.getElementById('edit-shift-info-text');
  if (infoEl) infoEl.textContent = 'Loading…';

  const startDateEl = document.getElementById('edit-shift-start-date');
  const startTimeEl = document.getElementById('edit-shift-start-time');
  const endDateEl   = document.getElementById('edit-shift-end-date');
  const endTimeEl   = document.getElementById('edit-shift-end-time');
  const descEl      = document.getElementById('edit-shift-description');
  if (startDateEl) startDateEl.value = '';
  if (startTimeEl) startTimeEl.value = '';
  if (endDateEl)   endDateEl.value   = '';
  if (endTimeEl)   endTimeEl.value   = '';
  if (descEl)      descEl.value      = '';

  openModal('modal-edit-shift');

  try {
    const shift    = await fetchShiftDetail(shiftId);
    _editShiftData = shift;
    _prefillEditShiftForm(shift);
  } catch (e) {
    if (infoEl) infoEl.textContent = 'Failed to load shift data.';
  }
};

window.handleEditShift = async function () {
  const btn   = document.getElementById('edit-shift-btn');
  const errEl = document.getElementById('edit-shift-error');

  const startDate = document.getElementById('edit-shift-start-date')?.value?.trim() || '';
  const startTime = document.getElementById('edit-shift-start-time')?.value?.trim() || '';
  const endDate   = document.getElementById('edit-shift-end-date')?.value?.trim()   || '';
  const endTime   = document.getElementById('edit-shift-end-time')?.value?.trim()   || '';
  const desc      = document.getElementById('edit-shift-description')?.value?.trim() || '';

  const showErr = msg => {
    if (errEl) { errEl.textContent = msg; errEl.style.display = 'block'; }
  };

  if (!startDate) { showErr('Please select a start date.'); return; }
  if (!startTime) { showErr('Please enter a start time.'); return; }
  if (!endDate)   { showErr('Please select an end date.'); return; }
  if (!endTime)   { showErr('Please enter an end time.');  return; }
  if (!_editShiftId) return;

  const start = convertLocalToUKISO(startDate, startTime);
  const end   = convertLocalToUKISO(endDate, endTime);

  if (errEl) errEl.style.display = 'none';
  if (btn)   { btn.textContent = 'Saving…'; btn.disabled = true; }

  try {
    await editShift(_editShiftId, { description: desc, start, end });

    closeModal('modal-edit-shift');
    showSuccess(
      'Shift updated',
      `${_editShiftData?.place_name || 'Shift'} has been updated.`,
      'success'
    );

    /* refresh the shift list */
    refreshCurrentShifts();

    /* if the detail panel is open for this shift, refresh it */
    const detailView = document.getElementById('shift-detail-view');
    if (detailView && detailView.style.display !== 'none' && _editShiftId) {
      openShiftDetail(_editShiftId);
    }
  } catch (e) {
    showErr(e.message || 'Failed to save changes. Please try again.');
  } finally {
    if (btn) { btn.textContent = 'Save changes'; btn.disabled = false; }
  }
};

/* ── Assign-staff modal ───────────────────────────────────────── */

function _assignUpdateBtn() {
  const btn = document.getElementById('assign-submit-btn');
  if (!btn) return;
  const n = _selectedAssignIds.size;
  btn.textContent = n > 0 ? `Assign ${n} selected` : 'Select staff to assign';
  btn.disabled    = n === 0;
}

function _assignUpdateSelectAllBtn() {
  const btn = document.getElementById('assign-select-all-btn');
  if (!btn) return;
  const allSelected = _assignFiltered.length > 0 && _assignFiltered.every(u => _selectedAssignIds.has(u.id));
  btn.textContent = allSelected ? 'Deselect all' : 'Select all';
}

/* Filter all fetched staff by name, reset to page 1, re-render */
window._assignFilterList = function () {
  const q = (document.getElementById('assign-search')?.value || '').trim().toLowerCase();
  _assignFiltered = q
    ? _assignAllItems.filter(u =>
        (u.name || '').toLowerCase().includes(q) ||
        (u.staff_id || '').toLowerCase().includes(q))
    : [..._assignAllItems];
  _assignPage = 1;
  _assignRenderCurrentPage();
};

/* Toggle a single staff member */
window._assignToggleStaff = function (userId, checked) {
  if (checked) _selectedAssignIds.add(userId);
  else         _selectedAssignIds.delete(userId);
  _assignUpdateBtn();
  _assignUpdateSelectAllBtn();
};

/* Toggle all filtered items (entire search result, not just current page) */
window._assignToggleAll = function () {
  const allChecked = _assignFiltered.length > 0 && _assignFiltered.every(u => _selectedAssignIds.has(u.id));
  _assignFiltered.forEach(u => {
    if (allChecked) _selectedAssignIds.delete(u.id);
    else            _selectedAssignIds.add(u.id);
  });
  _assignRenderCurrentPage();
  _assignUpdateBtn();
};

function _assignRenderList(items) {
  const listEl = document.getElementById('assign-staff-list');
  if (!listEl) return;

  if (!items.length) {
    listEl.innerHTML = `
      <div style="padding:48px 24px;text-align:center">
        <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.4"
             stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px">
          <circle cx="12" cy="8" r="4"/><path d="M4 20c0-4 3.6-7 8-7s8 3 8 7"/>
        </svg>
        <div style="color:var(--text-3);font-size:15px">All available staff are already assigned</div>
      </div>`;
    return;
  }

  listEl.innerHTML = items.map(u => {
    const displayName = u.name || '—';
    const ini     = displayName.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase() || '?';
    const checked = _selectedAssignIds.has(u.id) ? 'checked' : '';
    const licenseTag = u.license_type
      ? `<span style="font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.3px;
                      background:var(--g3);color:var(--g);padding:2px 8px;border-radius:10px">${u.license_type}</span>`
      : '<span style="font-size:12px;color:var(--text-3)">No licence on file</span>';
    const subLine = u.staff_id
      ? `<span style="font-size:11px;color:var(--text-3);margin-right:8px">${u.staff_id}</span>`
      : '';
    return `
      <label class="assign-staff-row"
             data-id="${u.id}"
             for="assign-chk-${u.id}"
             style="display:flex;align-items:center;gap:14px;
                    padding:13px 22px;width:100%;box-sizing:border-box;
                    cursor:pointer;border-bottom:1px solid var(--border);
                    transition:background .12s;user-select:none;background:#fff"
             onmouseover="this.style.background='#f4faf5'" onmouseout="this.style.background='#fff'">
        <input type="checkbox" id="assign-chk-${u.id}" value="${u.id}" ${checked}
               onchange="window._assignToggleStaff(${u.id}, this.checked)"
               style="width:17px;height:17px;accent-color:var(--g);flex-shrink:0;cursor:pointer">
        <div style="width:40px;height:40px;border-radius:50%;background:var(--g3);
                    display:flex;align-items:center;justify-content:center;
                    font-size:14px;font-weight:700;color:var(--g);flex-shrink:0;
                    border:2px solid #c8e6cf">${ini}</div>
        <div style="flex:1;min-width:0">
          <div style="font-size:14px;font-weight:500;color:var(--text);
                      white-space:nowrap;overflow:hidden;text-overflow:ellipsis;
                      margin-bottom:4px">${displayName}</div>
          <div style="display:flex;align-items:center;gap:4px;flex-wrap:wrap">
            ${subLine}${licenseTag}
          </div>
        </div>
      </label>`;
  }).join('');
}

/* Render the current page slice of _assignFiltered */
function _assignRenderCurrentPage() {
  const start = (_assignPage - 1) * _assignPageSize;
  const slice = _assignFiltered.slice(start, start + _assignPageSize);
  _assignRenderList(slice);
  _assignRenderPagination();
  _assignUpdateSelectAllBtn();
}

function _assignRenderPagination() {
  const el = document.getElementById('assign-pagination');
  if (!el) return;

  const total      = _assignFiltered.length;
  const totalPages = Math.max(1, Math.ceil(total / _assignPageSize));
  const hasPrev    = _assignPage > 1;
  const hasNext    = _assignPage < totalPages;

  if (totalPages <= 1 && total === 0) { el.innerHTML = ''; return; }

  el.innerHTML = `
    <span style="font-size:13px;color:var(--text-3)">
      Page ${_assignPage} of ${totalPages}
      <span style="margin-left:6px;color:var(--text-2)">(${total} total)</span>
    </span>
    <div style="display:flex;gap:6px">
      <button class="btn btn-sm" ${hasPrev ? '' : 'disabled'}
              onclick="window._assignGoPage(${_assignPage - 1})">
        <svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
        Prev
      </button>
      <button class="btn btn-sm" ${hasNext ? '' : 'disabled'}
              onclick="window._assignGoPage(${_assignPage + 1})">
        Next
        <svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>`;
}

window._assignGoPage = function (page) {
  _assignPage = page;
  _assignRenderCurrentPage();
};

async function _loadUnassignedStaff(shiftId) {
  const listEl = document.getElementById('assign-staff-list');
  if (!listEl) return;

  listEl.innerHTML = `<div style="padding:40px;text-align:center;color:var(--text-3);font-size:14px">Loading…</div>`;

  const errEl = document.getElementById('assign-error');
  if (errEl) errEl.style.display = 'none';

  try {
    /* Fetch all staff pages + current shift assignments in parallel */
    const [shiftDetail] = await Promise.all([
      fetchShiftDetail(shiftId).catch(() => null),
    ]);

    /* Fetch all pages of staff */
    let raw = [], page = 1;
    while (true) {
      const data  = await fetchStaffPage(page);
      const items = Array.isArray(data.items) ? data.items
                  : Array.isArray(data)        ? data : [];
      raw = raw.concat(items);
      if (!data.has_next || !items.length) break;
      page++;
    }

    /* Normalise: ensure every item has a `name` field used by the renderer */
    const active = raw.map(s => ({ ...s, name: (s.full_name || s.name || '').trim() }));

    /* Build the set of already-assigned user IDs for this shift */
    const assignedIds = new Set(
      (Array.isArray(shiftDetail?.assignments) ? shiftDetail.assignments : [])
        .map(a => Number(a.user_id))
        .filter(Boolean)
    );

    /* Keep only staff not yet assigned */
    const available = active.filter(s => !assignedIds.has(Number(s.id)));

    _assignAllItems = available;
    _assignFiltered = [...available];
    _assignPage     = 1;
    _assignRenderCurrentPage();
  } catch (e) {
    listEl.innerHTML = `
      <div style="padding:24px;text-align:center;color:var(--red);font-size:14px">
        Failed to load staff — ${e.message}
      </div>`;
  }
}

window.openAssignModal = function (shiftId, shiftName = '') {
  _assignShiftId     = shiftId;
  _assignShiftName   = shiftName;
  _selectedAssignIds = new Set();
  _assignPage        = 1;
  _assignAllItems    = [];
  _assignFiltered    = [];

  const titleEl = document.getElementById('assign-modal-title');
  if (titleEl) {
    titleEl.textContent = shiftName ? `Assign staff — ${shiftName}` : 'Assign staff';
  }

  const searchEl = document.getElementById('assign-search');
  if (searchEl) searchEl.value = '';

  const errEl = document.getElementById('assign-error');
  if (errEl) errEl.style.display = 'none';

  _assignUpdateBtn();
  openModal('modal-assign');
  _loadUnassignedStaff(shiftId);
};

window.handleAssignStaff = async function () {
  if (_selectedAssignIds.size === 0) return;

  const btn   = document.getElementById('assign-submit-btn');
  const errEl = document.getElementById('assign-error');
  const count = _selectedAssignIds.size;

  if (errEl) errEl.style.display = 'none';
  if (btn)   { btn.textContent = `Assigning ${count}…`; btn.disabled = true; }

  try {
    await assignStaff(_assignShiftId, [..._selectedAssignIds]);

    closeModal('modal-assign');
    showSuccess(
      'Staff assigned',
      `${count} staff member${count === 1 ? '' : 's'} assigned to ${_assignShiftName || 'the shift'}.`,
      'success'
    );

    /* refresh the shift list row counts */
    refreshCurrentShifts();

    /* if the detail panel is open for this shift, refresh it */
    const detailView = document.getElementById('shift-detail-view');
    if (detailView && detailView.style.display !== 'none' && _assignShiftId) {
      openShiftDetail(_assignShiftId);
    }

    _selectedAssignIds = new Set();
  } catch (e) {
    if (errEl) { errEl.textContent = e.message || 'Failed to assign staff.'; errEl.style.display = 'block'; }
    if (btn)   { btn.textContent = `Assign ${count} selected`; btn.disabled = false; }
  }
};

/* ── Add location modal helpers ───────────────────────────────── */
window.closeAddLocationModal = function () {
  closeModal('modal-add-location');
  /* reset form */
  setTimeout(() => {
    ['loc-place-name','loc-address','loc-postcode','loc-company',
     'loc-latitude','loc-longitude'].forEach(id => {
      const el = document.getElementById(id);
      if (el) el.value = '';
    });
    const status = document.getElementById('loc-postcode-status');
    if (status) { status.textContent = ''; status.style.display = 'none'; }
    const errEl = document.getElementById('loc-save-error');
    if (errEl) errEl.style.display = 'none';
    const preview = document.getElementById('loc-photo-preview');
    if (preview) preview.style.display = 'none';
    const photoName = document.getElementById('loc-photo-name');
    if (photoName) photoName.style.display = 'none';
    const picInput = document.getElementById('loc-picture-input');
    if (picInput) picInput.value = '';
  }, 300);
};

window.handleSaveLocation = async function () {
  const get = id => document.getElementById(id)?.value.trim() || '';
  const errEl = document.getElementById('loc-save-error');
  const btn   = document.getElementById('loc-save-btn');

  if (errEl) errEl.style.display = 'none';

  const place_name = get('loc-place-name');
  const postcode   = get('loc-postcode');
  const company    = get('loc-company');
  const address    = get('loc-address');

  /* basic validation */
  if (!place_name || !postcode || !company) {
    if (errEl) {
      errEl.textContent  = 'Place name, postcode and company are required.';
      errEl.style.display = 'block';
    }
    return;
  }

  let latitude  = parseFloat(get('loc-latitude'));
  let longitude = parseFloat(get('loc-longitude'));

  const picture = document.getElementById('loc-picture-input')?.files[0] || null;

  if (!picture) {
    if (errEl) {
      errEl.textContent  = 'A venue photo is required.';
      errEl.style.display = 'block';
    }
    return;
  }

  if (btn) { btn.textContent = 'Saving…'; btn.disabled = true; }

  /* coords are read-only — filled by postcode selection */
  if (!latitude || !longitude) {
    if (errEl) {
      errEl.textContent  = 'Please select a postcode from the dropdown to fill the coordinates.';
      errEl.style.display = 'block';
    }
    if (btn) { btn.textContent = 'Save location'; btn.disabled = false; }
    return;
  }

  try {
    const saved = await createLocation({ place_name, address, postcode, company, latitude, longitude, picture });
    prependLocation(saved);
    closeModal('modal-add-location');
    window.closeAddLocationModal();
    showSuccess('Location added', `${place_name} has been added to the directory.`, 'success');
  } catch (e) {
    if (errEl) {
      errEl.textContent  = e.message || 'Failed to save location. Please try again.';
      errEl.style.display = 'block';
    }
  } finally {
    if (btn) { btn.textContent = 'Save location'; btn.disabled = false; }
  }
};

/* ════════════════════════════════════════════════════════════════
   ADD-LOCATION — in-page view (mirrors modal-add-location)
   Shares the createLocation API + prependLocation with the modal.
═══════════════════════════════════════════════════════════════════ */
function showLocCreateView() {
  const list    = document.getElementById('loc-list-view');
  const detail  = document.getElementById('loc-detail');
  const create  = document.getElementById('loc-create-view');
  if (list)   list.style.display   = 'none';
  if (detail) detail.style.display = 'none';
  if (create) create.style.display = 'block';
}

function showLocListView() {
  const list    = document.getElementById('loc-list-view');
  const detail  = document.getElementById('loc-detail');
  const create  = document.getElementById('loc-create-view');
  if (create) create.style.display = 'none';
  if (detail) detail.style.display = 'none';
  if (list)   list.style.display   = 'block';
}

window.openLocationCreate = function () {
  showLocCreateView();
  document.getElementById('lc-form-body')?.scrollTo({ top: 0 });

  /* reset form fields */
  ['lc-place-name','lc-address','lc-postcode','lc-company',
   'lc-latitude','lc-longitude'].forEach(id => {
    const el = document.getElementById(id);
    if (el) el.value = '';
  });
  const status = document.getElementById('lc-postcode-status');
  if (status) { status.textContent = ''; status.style.display = 'none'; }
  const errEl = document.getElementById('lc-save-error');
  if (errEl) errEl.style.display = 'none';
  const preview = document.getElementById('lc-photo-preview');
  if (preview) preview.style.display = 'none';
  const photoName = document.getElementById('lc-photo-name');
  if (photoName) photoName.style.display = 'none';
  const picInput = document.getElementById('lc-picture-input');
  if (picInput) picInput.value = '';
};

window.closeLocationCreate = function () {
  showLocListView();
};

window.handleSaveLocationPage = async function () {
  const get   = id => document.getElementById(id)?.value.trim() || '';
  const errEl = document.getElementById('lc-save-error');
  const btn   = document.getElementById('lc-save-btn');

  if (errEl) errEl.style.display = 'none';

  const place_name = get('lc-place-name');
  const postcode   = get('lc-postcode');
  const company    = get('lc-company');
  const address    = get('lc-address');

  if (!place_name || !postcode || !company) {
    if (errEl) {
      errEl.textContent   = 'Place name, postcode and company are required.';
      errEl.style.display = 'block';
    }
    return;
  }

  let latitude  = parseFloat(get('lc-latitude'));
  let longitude = parseFloat(get('lc-longitude'));

  const picture = document.getElementById('lc-picture-input')?.files[0] || null;

  if (!picture) {
    if (errEl) {
      errEl.textContent   = 'A venue photo is required.';
      errEl.style.display = 'block';
    }
    return;
  }

  if (btn) { btn.textContent = 'Saving…'; btn.disabled = true; }

  if (!latitude || !longitude) {
    if (errEl) {
      errEl.textContent   = 'Please select a postcode from the dropdown to fill the coordinates.';
      errEl.style.display = 'block';
    }
    if (btn) { btn.textContent = 'Save location'; btn.disabled = false; }
    return;
  }

  try {
    const saved = await createLocation({ place_name, address, postcode, company, latitude, longitude, picture });
    prependLocation(saved);
    showLocListView();
    showSuccess('Location added', `${place_name} has been added to the directory.`, 'success');
  } catch (e) {
    if (errEl) {
      errEl.textContent   = e.message || 'Failed to save location. Please try again.';
      errEl.style.display = 'block';
    }
  } finally {
    if (btn) { btn.textContent = 'Save location'; btn.disabled = false; }
  }
};

/* Wire the location create form (postcode autocomplete + photo preview).
   Called once per navigate to the locations page — elements are fresh each visit. */
function wireLocationCreateForm() {
  wirePostcodeAutocomplete(
    'lc-postcode', 'lc-postcode-spinner',
    'lc-postcode-status', 'lc-latitude', 'lc-longitude'
  );

  const picInput = document.getElementById('lc-picture-input');
  if (picInput && !picInput.dataset.wired) {
    picInput.dataset.wired = '1';
    picInput.addEventListener('change', function () {
      const file = this.files[0];
      if (!file) return;
      const reader = new FileReader();
      reader.onload = e => {
        const img  = document.getElementById('lc-photo-img');
        const prev = document.getElementById('lc-photo-preview');
        const name = document.getElementById('lc-photo-name');
        if (img)  img.src = e.target.result;
        if (prev) prev.style.display = 'block';
        if (name) { name.textContent = file.name; name.style.display = 'block'; }
      };
      reader.readAsDataURL(file);
    });
  }
}

/* ── Revoke assignment ────────────────────────────────────────── */
window.revokeAssignment = function (btn, staffName, shiftName) {
  showConfirm({
    title:        'Revoke assignment',
    message:      'This will remove the staff member from the shift. They will be notified.',
    detail:       `${staffName}  ·  ${shiftName}`,
    confirmLabel: 'Revoke',
    variant:      'warning',
    onConfirm() {
      const row = btn.closest('tr');
      if (row) row.remove();
      showSuccess('Assignment revoked', `${staffName} has been removed from ${shiftName}.`, 'warning');
    }
  });
};


/* ════════════════════════════════════════════
   TOAST NOTIFICATION SYSTEM
════════════════════════════════════════════ */
function showToast(title, body) {
  let container = document.getElementById('toast-container');
  if (!container) {
    container = document.createElement('div');
    container.id = 'toast-container';
    container.style.cssText = 'position:fixed;top:20px;right:20px;z-index:99999;display:flex;flex-direction:column;gap:10px;pointer-events:none';
    document.body.appendChild(container);
  }

  const toast = document.createElement('div');
  toast.style.cssText = [
    'background:#fff;border:1px solid var(--border);border-radius:12px',
    'box-shadow:0 4px 20px rgba(0,0,0,.14);padding:14px 16px',
    'min-width:300px;max-width:360px;pointer-events:auto',
    'display:flex;gap:12px;align-items:flex-start',
    'animation:toastIn .3s cubic-bezier(.34,1.56,.64,1) forwards',
    'border-left:4px solid var(--g)'
  ].join(';');

  toast.innerHTML = `
    <div style="width:36px;height:36px;border-radius:50%;background:var(--g3);display:flex;align-items:center;justify-content:center;flex-shrink:0">
      <svg width="18" height="18" viewBox="0 0 16 16" fill="none" stroke="#038992" stroke-width="1.5"><path d="M8 1.5a5 5 0 0 1 5 5v3l1 2H2l1-2V6.5a5 5 0 0 1 5-5z"/><path d="M6.5 13.5a1.5 1.5 0 0 0 3 0"/></svg>
    </div>
    <div style="flex:1;min-width:0">
      <div style="font-size:14px;font-weight:600;color:var(--text);margin-bottom:2px">${title}</div>
      ${body ? `<div style="font-size:13px;color:var(--text-3);line-height:1.4">${body}</div>` : ''}
    </div>
    <button style="background:none;border:none;cursor:pointer;color:var(--text-3);padding:2px;flex-shrink:0"
            onclick="this.closest('.toast-item').remove()">
      <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M3 3l10 10M13 3L3 13"/></svg>
    </button>`;
  toast.className = 'toast-item';
  container.appendChild(toast);

  /* auto-dismiss after 5s */
  setTimeout(() => {
    toast.style.animation = 'toastOut .25s ease forwards';
    setTimeout(() => toast.remove(), 250);
  }, 5000);
}

/* ── Notification sound via Web Audio API ────────────────────── */
function playNotifSound() {
  try {
    const ctx  = new (window.AudioContext || window.webkitAudioContext)();
    const osc  = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.type = 'sine';
    osc.frequency.setValueAtTime(880, ctx.currentTime);
    osc.frequency.setValueAtTime(1100, ctx.currentTime + 0.1);
    gain.gain.setValueAtTime(0.25, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.5);
    osc.start(ctx.currentTime);
    osc.stop(ctx.currentTime + 0.5);
  } catch { /* AudioContext not available */ }
}

/* ── WebSocket for real-time notifications ───────────────────── */
let _ws               = null;
let _wsReconnectTimer = null;
let _wsKnownIds       = new Set();

/* Soft single-tone played on successful connection */
function playConnectSound() {
  try {
    const ctx  = new (window.AudioContext || window.webkitAudioContext)();
    const osc  = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.type = 'sine';
    osc.frequency.setValueAtTime(600, ctx.currentTime);
    gain.gain.setValueAtTime(0.12, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.4);
    osc.start(ctx.currentTime);
    osc.stop(ctx.currentTime + 0.4);
  } catch { /* AudioContext not available */ }
}

/* Refresh access token before reconnecting so an expired JWT doesn't block the socket */
async function _refreshTokenSilently() {
  try {
    const res = await fetch(`${API_BASE}${API.refresh}`, {
      method:  'POST',
      headers: { 'Content-Type': 'application/json' },
      body:    JSON.stringify({ refresh_token: getRefreshToken() }),
    });
    if (!res.ok) return;
    const data = await res.json();
    if (data.access_token) setTokens(data.access_token, data.refresh_token ?? getRefreshToken());
  } catch { /* silent — will reconnect with existing token */ }
}

function connectNotifWebSocket(userId) {
  if (_ws && _ws.readyState === WebSocket.OPEN) return;
  clearTimeout(_wsReconnectTimer);

  try {
    _ws = new WebSocket(getWsUrl(userId, getAccessToken()));

    _ws.onopen = () => {
      playConnectSound();
      showToast('Connected', 'Live updates are active.');
    };

    _ws.onmessage = (event) => {
      try {
        const data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
        const id    = data.id || data.notification_id;
        const title = data.title || 'New notification';
        const body  = data.body  || data.message || '';

        /* deduplicate — skip if we already showed this notification */
        if (id && _wsKnownIds.has(id)) return;
        if (id) _wsKnownIds.add(id);

        playNotifSound();
        showToast(title, body);

        /* bump badge first so prependNotification reads the updated count */
        const cur = parseInt(document.querySelector('.notif-badge')?.textContent || '0') || 0;
        updateNotifBadge(cur + 1);

        /* prepend to notifications page if it is open */
        prependNotification(data);
      } catch { /* malformed message */ }
    };

    _ws.onclose = () => {
      /* refresh token then reconnect after 5s — retries indefinitely */
      _wsReconnectTimer = setTimeout(async () => {
        await _refreshTokenSilently();
        connectNotifWebSocket(userId);
      }, 5000);
    };

    _ws.onerror = () => { _ws?.close(); };
  } catch {
    /* WebSocket constructor threw (e.g. bad URL) — retry after 5s */
    _wsReconnectTimer = setTimeout(() => connectNotifWebSocket(userId), 5000);
  }
}

/* ── Send notification handler ───────────────────────────────── */
let _selectedStaffIds = [];

window.handleSendNotification = async function () {
  const title   = document.getElementById('notif-send-title')?.value.trim();
  const message = document.getElementById('notif-send-message')?.value.trim();
  const errEl   = document.getElementById('notif-send-error');
  const btn     = document.getElementById('notif-send-btn');
  const isAll   = document.getElementById('notif-rec-all')?.checked;

  if (errEl) errEl.style.display = 'none';
  if (!title || !message) {
    if (errEl) { errEl.textContent = 'Title and message are required.'; errEl.style.display = 'block'; }
    return;
  }
  if (!isAll && _selectedStaffIds.length === 0) {
    if (errEl) { errEl.textContent = 'Please select at least one staff member.'; errEl.style.display = 'block'; }
    return;
  }

  if (btn) { btn.textContent = 'Sending…'; btn.disabled = true; }

  try {
    const result = await sendNotification({
      title,
      message,
      staff_ids: _selectedStaffIds,
      allStaff: isAll
    });
    closeModal('modal-send-notification');
    /* reset form */
    document.getElementById('notif-send-title').value   = '';
    document.getElementById('notif-send-message').value = '';
    _selectedStaffIds = [];
    document.getElementById('notif-selected-staff').innerHTML = '';

    const recipientCount = result.user_count;
    const recipients = recipientCount === 1 ? 'recipient' : 'recipients';
    const pushQueued = result.push_queued !== false;
    const message = pushQueued
      ? `Saved to ${recipientCount} in-app ${recipients}; push delivery queued.`
      : `Saved to ${recipientCount} in-app ${recipients}, but push delivery could not be queued.`;
    showSuccess(
      pushQueued ? 'Notification saved' : 'Notification saved; push not queued',
      message,
      pushQueued ? 'success' : 'warning'
    );
  } catch (e) {
    if (errEl) { errEl.textContent = e.message || 'Failed to send.'; errEl.style.display = 'block'; }
  } finally {
    if (btn) { btn.textContent = 'Send'; btn.disabled = false; }
  }
};

/* ── Download staff document via /users/download/{field}/{userId} ── */
window.downloadDoc = async function (field, userId) {
  try {
    const url = await downloadDocument(field, userId);
    window.open(url, '_blank');
  } catch (e) {
    const msg = e.message?.includes('404')
      ? 'Document not found on the server.'
      : (e.message || 'Failed to load document.');
    showSuccess('Could not open document', msg, 'warning');
  }
};

const PAGE_TITLES = {
  dashboard:     'Dashboard',
  staff:         'Staff directory',
  shifts:        'Schedule',
  assignments:   'Assignments',
  attendance:    'Attendance',
  performance:   'Performance',
  rota:          'Weekly rota',
  locations:     'Locations',
  notifications: 'Notifications'
};

const PAGE_SECTIONS = {
  dashboard:     'Overview',
  staff:         'People',
  shifts:        'Operations · Schedule',
  assignments:   'Operations · Staffing',
  attendance:    'Operations · Monitoring',
  performance:   'Operations · Insights',
  rota:          'Operations · Schedule',
  locations:     'Settings',
  notifications: 'Settings'
};

const pageCache = {};
let _navGen = 0; // increments on every navigate; lets setTimeout callbacks check they're still current

async function navigate(page) {
  const legacyClockinLogs = page === 'clockin-logs';
  if (legacyClockinLogs) page = 'attendance';

  const gen = ++_navGen;
  /* persist current page in the URL hash so reload restores it */
  if (window.location.hash !== `#${page}`) {
    window.history.replaceState(null, '', `#${page}`);
  }

  /* update sidebar + topbar immediately */
  document.querySelectorAll('.nav-item').forEach(el => {
    el.classList.remove('active');
    el.removeAttribute('aria-current');
  });
  const activeNavItem = document.querySelector(`[data-page="${page === 'rota' ? 'shifts' : page}"]`);
  activeNavItem?.classList.add('active');
  activeNavItem?.setAttribute('aria-current', 'page');
  document.getElementById('page-title').textContent = PAGE_TITLES[page] || page;
  document.getElementById('breadcrumb').textContent  = PAGE_SECTIONS[page] || '';

  const content       = document.getElementById('content');
  const isFirstVisit  = !pageCache[page];

  /* show nav loader + skeleton on first visit */
  if (isFirstVisit) {
    showNavLoader();
    content.innerHTML = getSkeleton(page);
    triggerPageTransition(content);
  }

  /* fetch real content */
  try {
    if (!pageCache[page]) {
      const res = await fetch(`pages/${page}.html`, { cache: 'reload' });
      if (!res.ok) throw new Error(`${res.status}`);
      pageCache[page] = await res.text();
    }
  } catch (e) {
    hideNavLoader();
    content.innerHTML =
      `<div style="padding:60px;text-align:center;color:var(--text-3)">Failed to load page — ${e.message}</div>`;
    return;
  }

  /* inject real content with transition */
  /* Reset any inline styles left over from the location-create view */
  content.style.overflow      = '';
  content.style.display       = '';
  content.style.flexDirection = '';
  content.innerHTML = pageCache[page];
  triggerPageTransition(content);
  hideNavLoader();

  /* page-specific setup */
  switch (page) {
    case 'dashboard':
      renderDashboard();
      break;
    case 'staff':
      initStaffPage();
      showStaffList();
      break;
    case 'shifts':
      renderShifts();
      break;
    case 'assignments':
      initAssignmentsPage();
      break;
    case 'attendance':
      renderAttendance(legacyClockinLogs ? 'location-exceptions' : 'attendance');
      break;
    case 'performance':
      renderPerformance();
      setTimeout(() => { if (_navGen === gen) initCharts(); }, 120);
      break;
    case 'rota':
      renderRotaPage();
      break;
    case 'locations':
      renderLocations();
      wireLocationCreateForm();
      break;
    case 'notifications':
      renderNotifications();
      break;
  }

  /* run entrance animations and lazy load images */
  requestAnimationFrame(() => {
    animateEntrance();
    lazyLoadImages();
  });
}

/* ── Reusable postcode autocomplete ──────────────────────────── */
function wirePostcodeAutocomplete(inputId, spinnerId, statusId, latId, lngId) {
  const pcInput = document.getElementById(inputId);
  const pcWrap  = pcInput?.parentElement;
  if (!pcInput || !pcWrap) return;
  if (pcInput.dataset.pcWired) return;   // never bind the same input twice
  pcInput.dataset.pcWired = '1';

  const dropdown = document.createElement('ul');
  dropdown.style.cssText = [
    'position:absolute;top:100%;left:0;right:0;z-index:9999',
    'background:#fff;border:1.5px solid var(--border);border-top:none',
    'border-radius:0 0 10px 10px;box-shadow:0 6px 18px rgba(0,0,0,.1)',
    'list-style:none;margin:0;padding:4px 0;display:none;max-height:220px;overflow-y:auto'
  ].join(';');
  pcWrap.appendChild(dropdown);

  const closeDropdown = () => { dropdown.style.display = 'none'; dropdown.innerHTML = ''; };
  const spinner  = document.getElementById(spinnerId);
  const statusEl = document.getElementById(statusId);
  let _timer = null;

  pcInput.addEventListener('input', () => {
    clearTimeout(_timer);
    const q = pcInput.value.trim();
    if (q.length < 2) { closeDropdown(); return; }

    _timer = setTimeout(async () => {
      if (spinner) spinner.style.display = '';
      try {
        const res  = await fetch(`https://api.postcodes.io/postcodes/${encodeURIComponent(q)}/autocomplete`);
        const json = await res.json();
        const list = json.result || [];
        closeDropdown();
        if (!list.length) return;

        dropdown.style.display = 'block';
        list.slice(0, 8).forEach(pc => {
          const li = document.createElement('li');
          li.textContent = pc;
          li.style.cssText = 'padding:9px 14px;cursor:pointer;font-size:14px;color:var(--text)';
          li.addEventListener('mouseenter', () => li.style.background = 'var(--g3)');
          li.addEventListener('mouseleave', () => li.style.background = '');
          li.addEventListener('mousedown', async (e) => {
            e.preventDefault();
            pcInput.value = pc;
            closeDropdown();
            if (statusEl) { statusEl.textContent = ''; statusEl.style.display = 'none'; }
            if (spinner) spinner.style.display = '';
            try {
              const coords = await lookupPostcode(pc);
              const latEl  = document.getElementById(latId);
              const lngEl  = document.getElementById(lngId);
              if (latEl) latEl.value = coords.latitude;
              if (lngEl) lngEl.value = coords.longitude;
              if (statusEl) {
                statusEl.textContent   = '✓ Coordinates filled automatically';
                statusEl.style.color   = '#038992';
                statusEl.style.display = 'block';
              }
            } catch {
              if (statusEl) {
                statusEl.textContent   = '⚠ Could not get coordinates for this postcode';
                statusEl.style.color   = '#b45309';
                statusEl.style.display = 'block';
              }
            } finally {
              if (spinner) spinner.style.display = 'none';
            }
          });
          dropdown.appendChild(li);
        });
      } catch {
        closeDropdown();
      } finally {
        if (spinner) spinner.style.display = 'none';
      }
    }, 300);
  });

  pcInput.addEventListener('blur', () => setTimeout(closeDropdown, 150));
  document.addEventListener('click', e => { if (!pcWrap.contains(e.target)) closeDropdown(); });
}

/* ── Handle edit location save ───────────────────────────────── */
window.handleEditLocation = async function () {
  const get    = id => document.getElementById(id)?.value.trim() || '';
  const errEl  = document.getElementById('loc-edit-error');
  const btn    = document.getElementById('loc-edit-save-btn');
  const loc    = window._currentLocationForEdit;

  /* grab id from the module — locations.js exposes _currentLocation via openEditLocationModal */
  if (!loc) return;

  if (errEl) errEl.style.display = 'none';

  const place_name = get('loc-edit-place-name');
  const postcode   = get('loc-edit-postcode');
  const company    = get('loc-edit-company');
  const address    = get('loc-edit-address');
  const latitude   = parseFloat(get('loc-edit-latitude'));
  const longitude  = parseFloat(get('loc-edit-longitude'));

  if (!place_name || !postcode || !company) {
    if (errEl) { errEl.textContent = 'Place name, postcode and company are required.'; errEl.style.display = 'block'; }
    return;
  }
  if (!latitude || !longitude) {
    if (errEl) { errEl.textContent = 'Please select a postcode from the dropdown to fill coordinates.'; errEl.style.display = 'block'; }
    return;
  }

  if (btn) { btn.textContent = 'Saving…'; btn.disabled = true; }

  const picture = document.getElementById('loc-edit-picture-input')?.files[0] || null;

  try {
    const updated = await editLocation(loc.id, { place_name, address, postcode, company, latitude, longitude, picture });
    updateLocationInList(updated);
    closeModal('modal-edit-location');
    showSuccess('Location updated', `${place_name} has been saved.`, 'success');
  } catch (e) {
    if (errEl) { errEl.textContent = e.message || 'Failed to save. Please try again.'; errEl.style.display = 'block'; }
  } finally {
    if (btn) { btn.textContent = 'Save changes'; btn.disabled = false; }
  }
};

async function loadModals() {
  const names = [
    'modal-add-staff',
    'modal-edit-staff',
    'modal-add-shift',
    'modal-edit-shift',
    'modal-assign',
    'modal-add-location',
    'modal-confirm-suspend',
    'modal-confirm-close',
    'modal-confirm-reinstate',
    'modal-confirm-generic',
    'modal-success',
    'modal-edit-location',
    'modal-send-notification'
  ];
  for (const name of names) {
    try {
      const res = await fetch(`modals/${name}.html`, { cache: 'reload' });
      if (!res.ok) throw new Error(`${res.status}`);
      const html = await res.text();
      document.body.insertAdjacentHTML('beforeend', html);
    } catch (e) {
      console.warn(`Could not load modal: ${name} (${e.message})`);
    }
  }

  document.querySelectorAll('.modal-backdrop').forEach(el => {
    el.addEventListener('click', function (e) {
      if (e.target === this) this.classList.remove('open');
    });
  });

  document.getElementById('photo-upload-input')?.addEventListener('change', function () {
    const file = this.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = e => {
      const prev = document.getElementById('photo-preview');
      if (prev) prev.innerHTML =
        `<img src="${e.target.result}" style="width:64px;height:64px;border-radius:50%;object-fit:cover">`;
    };
    reader.readAsDataURL(file);
  });

  /* ── Location photo preview ───────────────────────────────────── */
  document.getElementById('loc-picture-input')?.addEventListener('change', function () {
    const file = this.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = e => {
      const img  = document.getElementById('loc-photo-img');
      const prev = document.getElementById('loc-photo-preview');
      const name = document.getElementById('loc-photo-name');
      if (img)  img.src = e.target.result;
      if (prev) prev.style.display = 'block';
      if (name) { name.textContent = file.name; name.style.display = 'block'; }
    };
    reader.readAsDataURL(file);
  });

  /* ── Postcode autocomplete (postcodes.io) ───────────────────── */
  wirePostcodeAutocomplete(
    'loc-postcode', 'loc-postcode-spinner',
    'loc-postcode-status', 'loc-latitude', 'loc-longitude'
  );

  /* ── Edit location photo preview ─────────────────────────────── */
  document.getElementById('loc-edit-picture-input')?.addEventListener('change', function () {
    const file = this.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = e => {
      const img  = document.getElementById('loc-edit-photo-img');
      const prev = document.getElementById('loc-edit-photo-preview');
      const name = document.getElementById('loc-edit-photo-name');
      if (img)  img.src = e.target.result;
      if (prev) prev.style.display = 'block';
      if (name) { name.textContent = file.name; name.style.display = 'block'; }
    };
    reader.readAsDataURL(file);
  });

  /* ── Postcode autocomplete for edit modal ─────────────────────── */
  wirePostcodeAutocomplete(
    'loc-edit-postcode', 'loc-edit-postcode-spinner',
    'loc-edit-postcode-status', 'loc-edit-latitude', 'loc-edit-longitude'
  );

  /* ripple on modal buttons */
  addRippleEffect();
}

/* ── Populate sidebar/topbar with real user data ─────────────── */
function populateSidebar() {
  const session = getSession();
  if (!session) return;

  const name     = session.full_name || 'Admin';
  const role     = session.role
    ? session.role.charAt(0).toUpperCase() + session.role.slice(1)
    : 'Administrator';
  const initials = name.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase();

  const nameEl         = document.querySelector('.sidebar-user-name');
  const roleEl         = document.querySelector('.sidebar-user-role');
  const avatarEl       = document.querySelector('.sidebar-user-avatar');
  const topbarAvatarEl = document.querySelector('.topbar-avatar');

  if (nameEl)         nameEl.textContent         = name;
  if (roleEl)         roleEl.textContent          = role;
  if (avatarEl)       avatarEl.textContent        = initials;
  if (topbarAvatarEl) topbarAvatarEl.textContent  = initials;

  /* ── Timezone & live-clock widget ─────────────────────────── */
  const tz       = Intl.DateTimeFormat().resolvedOptions().timeZone; // e.g. "America/New_York"
  const timeEl   = document.getElementById('sidebar-tz-time');
  const zoneEl   = document.getElementById('sidebar-tz-zone');

  function formatTZLabel(ianaZone) {
    /* "America/New_York" → "New York" */
    const city = (ianaZone.split('/').pop() || ianaZone).replace(/_/g, ' ');
    const now   = new Date();
    const offset = now.toLocaleString('en-US', { timeZone: ianaZone, timeZoneName: 'short' })
                       .match(/[A-Z]{2,5}[+-]?\d*$/)?.[0] || '';
    return { city, offset };
  }

  function tickClock() {
    if (!timeEl) return;
    const now = new Date();
    timeEl.textContent = now.toLocaleTimeString('en-US', {
      hour: '2-digit', minute: '2-digit', hour12: true, timeZone: tz
    });
  }

  /* Show timezone name immediately */
  if (zoneEl) {
    const { city, offset } = formatTZLabel(tz);
    zoneEl.textContent = `${city}${offset ? ' · ' + offset : ''}`;
  }

  tickClock();
  /* Tick every minute, aligned to the next full minute */
  const msUntilNextMinute = (60 - new Date().getSeconds()) * 1000 - new Date().getMilliseconds();
  setTimeout(() => {
    tickClock();
    setInterval(tickClock, 60_000);
  }, msUntilNextMinute);

  /* Attempt reverse-geocode to get real city/country using browser geolocation */
  if (navigator.geolocation && zoneEl) {
    navigator.geolocation.getCurrentPosition(
      async pos => {
        try {
          const { latitude: lat, longitude: lon } = pos.coords;
          const r = await fetch(
            `https://nominatim.openstreetmap.org/reverse?lat=${lat}&lon=${lon}&format=json`,
            { headers: { 'Accept-Language': 'en' } }
          );
          if (!r.ok) return;
          const data = await r.json();
          const city    = data.address?.city || data.address?.town || data.address?.village || data.address?.county || '';
          const country = data.address?.country || '';
          const { offset } = formatTZLabel(tz);
          if (city && zoneEl) zoneEl.textContent = `${city}, ${country}${offset ? ' · ' + offset : ''}`;
        } catch { /* silent — keep the timezone name */ }
      },
      () => { /* permission denied — timezone name is already shown */ },
      { timeout: 8000 }
    );
  }
}

/* ── Auth ─────────────────────────────────────────────────────── */
function showPortal() {
  const loginScreen = document.getElementById('login-screen');
  const portal      = document.querySelector('.portal');
  loginScreen.classList.add('fade-out');
  portal.classList.add('visible');
  setTimeout(() => { loginScreen.style.display = 'none'; }, 400);
}

function showLogin() {
  const loginScreen = document.getElementById('login-screen');
  const portal      = document.querySelector('.portal');
  loginScreen.style.display = 'flex';
  portal.classList.remove('visible');
  requestAnimationFrame(() => {
    loginScreen.style.opacity = '';
    loginScreen.classList.remove('fade-out');
  });

  /* reset button state in case it was left disabled after a successful login */
  const btn = document.getElementById('login-btn');
  if (btn) { btn.textContent = 'Sign in'; btn.disabled = false; }
  const errorEl = document.getElementById('login-error');
  if (errorEl) errorEl.classList.remove('visible');
}

function handleLogout() {
  logout();
  showLogin();
}

function wireLoginForm() {
  const btn      = document.getElementById('login-btn');
  const emailEl  = document.getElementById('login-email');
  const passEl   = document.getElementById('login-password');
  const errorEl  = document.getElementById('login-error');

  async function attempt() {
    errorEl.classList.remove('visible');
    btn.textContent = 'Signing in…';
    btn.disabled    = true;

    try {
      await loginAsync(emailEl.value, passEl.value);
      showPortal();
      populateSidebar();
      await initPortal();
    } catch (e) {
      const msg = (e instanceof TypeError)
        ? 'Cannot reach the server. This is likely a CORS issue — ask the API team to allow this origin.'
        : (e.message || 'Invalid email or password.');
      errorEl.textContent = msg;
      errorEl.classList.add('visible');
      emailEl.focus();
      btn.textContent = 'Sign in';
      btn.disabled    = false;
    }
  }

  /* password show/hide toggle */
  document.getElementById('toggle-password')?.addEventListener('click', function () {
    const isHidden = passEl.type === 'password';
    passEl.type = isHidden ? 'text' : 'password';
    document.getElementById('eye-open').style.display   = isHidden ? 'none'  : '';
    document.getElementById('eye-closed').style.display = isHidden ? ''      : 'none';
  });

  btn.addEventListener('click', attempt);
  [emailEl, passEl].forEach(el => {
    el.addEventListener('keydown', e => { if (e.key === 'Enter') attempt(); });
  });

  /* ripple on login button */
  addRippleEffect();
}

function wireLogoutButtons() {
  document.getElementById('sidebar-logout')?.addEventListener('click', handleLogout);
  document.getElementById('topbar-logout')?.addEventListener('click', handleLogout);
}

/* ── Global topbar search ────────────────────────────────────── */
function wireGlobalSearch() {
  const input    = document.getElementById('global-search-input');
  const dropdown = document.getElementById('global-search-dropdown');
  const wrap     = document.getElementById('global-search-wrap');
  if (!input || !dropdown) return;

  const close = () => { dropdown.style.display = 'none'; dropdown.innerHTML = ''; };

  let _timer = null;

  input.addEventListener('input', () => {
    clearTimeout(_timer);
    const q = input.value.trim();
    if (q.length < 2) { close(); return; }

    _timer = setTimeout(async () => {
      dropdown.innerHTML = `<div style="padding:16px;text-align:center;color:var(--text-3);font-size:13px">Searching…</div>`;
      dropdown.style.display = 'block';

      /* run staff + location searches in parallel */
      const [staffRes, locRes] = await Promise.allSettled([
        fetchUsersByName(q, 1).catch(() => ({ items: [] })),
        import('./api/locations-api.js')
          .then(m => m.searchLocations(q)).catch(() => [])
      ]);

      const staff = staffRes.value?.items || [];
      const locs  = Array.isArray(locRes.value) ? locRes.value : [];

      if (!staff.length && !locs.length) {
        dropdown.innerHTML = `<div style="padding:16px;text-align:center;color:var(--text-3);font-size:13px">No results for "${q}"</div>`;
        return;
      }

      let html = '';

      if (staff.length) {
        html += `<div style="padding:8px 14px 4px;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.6px;color:var(--text-3)">Staff</div>`;
        html += staff.slice(0, 5).map(s => `
          <div class="gs-item" data-type="staff" data-id="${s.id}"
               style="display:flex;align-items:center;gap:10px;padding:10px 14px;cursor:pointer;transition:background .12s">
            <div style="width:34px;height:34px;border-radius:50%;background:var(--g3);display:flex;align-items:center;justify-content:center;font-size:12px;font-weight:700;color:var(--g);flex-shrink:0">
              ${(s.full_name || '?').split(' ').map(w => w[0]).join('').slice(0,2).toUpperCase()}
            </div>
            <div style="min-width:0">
              <div style="font-size:14px;font-weight:500;color:var(--text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${s.full_name || s.email}</div>
              <div style="font-size:12px;color:var(--text-3)">${s.staff_id || ''} ${s.license_type ? '· ' + s.license_type : ''}</div>
            </div>
            <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="var(--text-3)" stroke-width="1.8" style="margin-left:auto;flex-shrink:0"><path d="M6 3l5 5-5 5"/></svg>
          </div>`).join('');
      }

      if (locs.length) {
        html += `<div style="padding:8px 14px 4px;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.6px;color:var(--text-3);${staff.length ? 'border-top:1px solid var(--border);margin-top:4px' : ''}">Locations</div>`;
        html += locs.slice(0, 4).map(l => `
          <div class="gs-item" data-type="location" data-id="${l.id}"
               style="display:flex;align-items:center;gap:10px;padding:10px 14px;cursor:pointer;transition:background .12s">
            <div style="width:34px;height:34px;border-radius:50%;background:var(--g3);display:flex;align-items:center;justify-content:center;flex-shrink:0">
              <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="#038992" stroke-width="1.5"><path d="M8 1.5C5.5 1.5 3.5 3.5 3.5 6c0 3.5 4.5 8.5 4.5 8.5S12.5 9.5 12.5 6c0-2.5-2-4.5-4.5-4.5z"/><circle cx="8" cy="6" r="1.5"/></svg>
            </div>
            <div style="min-width:0">
              <div style="font-size:14px;font-weight:500;color:var(--text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${l.place_name}</div>
              <div style="font-size:12px;color:var(--text-3)">${[l.address, l.postcode].filter(Boolean).join(', ')}</div>
            </div>
            <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="var(--text-3)" stroke-width="1.8" style="margin-left:auto;flex-shrink:0"><path d="M6 3l5 5-5 5"/></svg>
          </div>`).join('');
      }

      dropdown.innerHTML = html;
      dropdown.style.display = 'block';

      /* hover highlight */
      dropdown.querySelectorAll('.gs-item').forEach(el => {
        el.addEventListener('mouseenter', () => el.style.background = 'var(--g3)');
        el.addEventListener('mouseleave', () => el.style.background = '');
      });

      /* click handlers */
      dropdown.querySelectorAll('.gs-item[data-type="staff"]').forEach(el => {
        el.addEventListener('mousedown', async (e) => {
          e.preventDefault();
          close();
          input.value = '';
          await navigate('staff');
          await openStaffDetail(parseInt(el.dataset.id));
        });
      });

      dropdown.querySelectorAll('.gs-item[data-type="location"]').forEach(el => {
        el.addEventListener('mousedown', async (e) => {
          e.preventDefault();
          close();
          input.value = '';
          await navigate('locations');
          window.openLocationDetail(parseInt(el.dataset.id));
        });
      });
    }, 350);
  });

  input.addEventListener('blur', () => setTimeout(close, 150));
  document.addEventListener('click', e => { if (!wrap.contains(e.target)) close(); });
}

function initSidebarToggle() {
  const portal = document.querySelector('.portal');
  const button = document.getElementById('sidebar-collapse');
  if (!portal || !button || button.dataset.sidebarToggleBound === 'true') return;
  button.dataset.sidebarToggleBound = 'true';

  const applyState = collapsed => {
    portal.classList.toggle('sidebar-collapsed', collapsed);
    button.setAttribute('aria-expanded', String(!collapsed));
    button.setAttribute('aria-label', collapsed ? 'Expand navigation' : 'Collapse navigation');
    button.title = collapsed ? 'Expand navigation' : 'Collapse navigation';
  };

  let collapsed = false;
  try {
    collapsed = window.localStorage.getItem('portal-sidebar-collapsed') === 'true';
  } catch (error) {
    console.warn('Could not restore the sidebar preference.', error);
  }
  applyState(collapsed);

  button.addEventListener('click', () => {
    collapsed = !portal.classList.contains('sidebar-collapsed');
    applyState(collapsed);
    try {
      window.localStorage.setItem('portal-sidebar-collapsed', String(collapsed));
    } catch (error) {
      console.warn('Could not save the sidebar preference.', error);
    }
  });
}

async function initPortal() {
  await loadModals();
  initSidebarToggle();

  document.querySelectorAll('.nav-item[data-page]').forEach(el => {
    el.addEventListener('click', () => navigate(el.dataset.page));
  });

  document.getElementById('notif-bell')
    ?.addEventListener('click', () => navigate('notifications'));

  /* restore page from URL hash, fall back to dashboard */
  const VALID_PAGES = new Set(Object.keys(PAGE_TITLES));
  const hashPage = window.location.hash.slice(1);
  await navigate(VALID_PAGES.has(hashPage) || hashPage === 'clockin-logs' ? hashPage : 'dashboard');

  /* ── Global topbar search ───────────────────────────────────── */
  wireGlobalSearch();

  /* load initial unread count + start WebSocket */
  const session = getSession();
  if (session?.user_id) {
    fetchNotifications(1).then(data => {
      updateNotifBadge(data.unread_count || 0);
    }).catch(() => {});
    connectNotifWebSocket(session.user_id);
  }

  /* wire recipient toggle in send-notification modal */
  document.querySelectorAll('input[name="notif-recipients"]').forEach(radio => {
    radio.addEventListener('change', () => {
      const wrap = document.getElementById('notif-specific-wrap');
      if (wrap) wrap.style.display = radio.value === 'specific' ? 'block' : 'none';
    });
  });

  /* wire staff search in send-notification modal */
  let _searchTimer = null;
  document.getElementById('notif-staff-search')?.addEventListener('input', function () {
    clearTimeout(_searchTimer);
    const q = this.value.trim();
    const results = document.getElementById('notif-staff-results');
    if (q.length < 2) { if (results) results.style.display = 'none'; return; }
    _searchTimer = setTimeout(async () => {
      try {
        const data = await fetchUsersByName(q, 1);
        const items = data.items || [];
        if (!results) return;
        if (!items.length) { results.style.display = 'none'; return; }
        results.style.display = 'block';
        results.innerHTML = items.slice(0, 6).map(u => `
          <div data-id="${u.id}" data-name="${u.full_name || u.email}"
               style="padding:9px 14px;cursor:pointer;font-size:14px;border-bottom:1px solid var(--border)"
               onmouseover="this.style.background='var(--g3)'"
               onmouseout="this.style.background=''">
            ${u.full_name || u.email} <span style="font-size:12px;color:var(--text-3)">${u.staff_id || ''}</span>
          </div>`).join('');
        results.querySelectorAll('[data-id]').forEach(el => {
          el.addEventListener('click', () => {
            const id   = parseInt(el.dataset.id);
            const name = el.dataset.name;
            if (!_selectedStaffIds.includes(id)) {
              _selectedStaffIds.push(id);
              const chip = document.createElement('span');
              chip.style.cssText = 'display:inline-flex;align-items:center;gap:5px;background:var(--g3);color:var(--g);padding:3px 10px;border-radius:20px;font-size:13px;font-weight:500';
              chip.innerHTML = `${name}<button data-id="${id}" style="background:none;border:none;cursor:pointer;color:var(--g);font-size:14px;line-height:1" onclick="this.closest('span').remove();_selectedStaffIds=_selectedStaffIds.filter(x=>x!==${id})">×</button>`;
              document.getElementById('notif-selected-staff')?.appendChild(chip);
            }
            results.style.display = 'none';
            document.getElementById('notif-staff-search').value = '';
          });
        });
      } catch { /* silent */ }
    }, 350);
  });
}

async function initApp() {
  setForceLogoutHandler(showLogin);

  wireLoginForm();
  wireLogoutButtons();

  if (isLoggedIn()) {
    showPortal();
    populateSidebar();
    await initPortal();
  } else {
    showLogin();
  }
}

document.addEventListener('DOMContentLoaded', initApp);
