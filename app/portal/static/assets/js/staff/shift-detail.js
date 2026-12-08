import { fetchShiftDetail, unassignStaff, cancelShift,
         clockInJSON, clockOutJSON }                  from '../api/shifts-api.js';
import { fetchAttendanceByDate }                       from '../api/attendance-api.js';
import { showConfirm, showSuccess }                    from '../ui.js';
import { pill, parseUKDate }                           from '../utils.js';
import { API_BASE }                                    from '../config.js';

let _currentShift = null;

/* ── Helpers ──────────────────────────────────────────────────── */
function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

function fmtTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true }) : '—';
}

function fmtDate(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleDateString('en-GB', { weekday: 'long', day: '2-digit', month: 'long', year: 'numeric' }) : '—';
}

function fmtDateTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  if (!d) return '—';
  const date = d.toLocaleDateString('en-GB', { weekday: 'short', day: '2-digit', month: 'short', year: 'numeric' });
  const time = d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true });
  return `${date}, ${time}`;
}

function fmtClock(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', hour12: true }) : '—';
}

function avatarDiv(name, size = 36) {
  const ini = name
    ? name.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase()
    : '?';
  return `<div style="width:${size}px;height:${size}px;border-radius:50%;background:var(--g3);display:flex;align-items:center;justify-content:center;font-size:${Math.round(size * 0.35)}px;font-weight:700;color:var(--g);flex-shrink:0">${ini}</div>`;
}

function shiftStatusPill(shift) {
  if (shift.status === 'cancelled' || shift.status === 'Cancelled') return `<span class="pill pill-red">Cancelled</span>`;
  const now   = new Date();
  const start = parseUKDate(shift.start);
  const end   = parseUKDate(shift.end);
  if (end && now > end)    return `<span class="pill pill-gray">Completed</span>`;
  if (start && now >= start) return `<span class="pill pill-amber">Ongoing</span>`;
  return `<span class="pill pill-green">Upcoming</span>`;
}

/* ── Show / hide the detail vs list view ─────────────────────── */
function showDetail() {
  const listView   = document.getElementById('shifts-list-view');
  const detailView = document.getElementById('shift-detail-view');
  if (listView)   listView.style.display   = 'none';
  if (detailView) detailView.style.display = 'block';
}

function showList() {
  const listView   = document.getElementById('shifts-list-view');
  const detailView = document.getElementById('shift-detail-view');
  if (listView)   listView.style.display   = '';
  if (detailView) detailView.style.display = 'none';
}

/* ── Public: open the detail panel ───────────────────────────── */
export async function openShiftDetail(shiftId) {
  const panel = document.getElementById('shift-detail-view');
  if (!panel) return;

  showDetail();
  panel.innerHTML = `
    <div style="padding:48px;text-align:center;color:var(--text-3)">
      <div class="sk-line" style="width:40%;margin:0 auto 12px"></div>
      <div class="sk-line" style="width:60%;margin:0 auto"></div>
    </div>`;

  try {
    const shift = await fetchShiftDetail(shiftId);

    /* Use attendance endpoint (same as attendance page) to get clock times + assignment_id */
    const baseList = Array.isArray(shift.assignments) ? shift.assignments : [];
    let enriched   = baseList.map(u => ({
      assignment_id: u.assignment_id ?? u.assign_id ?? null,
      user_id: u.user_id,
      full_name: u.full_name ?? null, phone: u.phone ?? null,
      profile_pic: u.profile_pic ?? null, attendance: null,
    }));

    const dateStr = shift.start ? shift.start.slice(0, 10) : null;
    if (dateStr && baseList.length) {
      try {
        const attData = await fetchAttendanceByDate(dateStr);
        const raw = Array.isArray(attData)        ? attData
                  : Array.isArray(attData?.results) ? attData.results
                  : Array.isArray(attData?.items)   ? attData.items
                  : Array.isArray(attData?.data)    ? attData.data
                  : [];

        /* Only use attendance records that belong to this specific shift */
        const attMap = {};
        for (const a of raw) {
          const uid = a.user_id;
          if (!uid) continue;
          if (Number(a.shift_id) === Number(shiftId)) {
            attMap[uid] = a;
          }
        }

        enriched = baseList.map(u => {
          const a = attMap[u.user_id] || null;
          return {
            assignment_id: u.assignment_id ?? u.assign_id ?? a?.assignment_id ?? a?.assign_id ?? null,
            user_id:       u.user_id,
            full_name:     u.full_name  ?? a?.full_name  ?? null,
            phone:         u.phone      ?? a?.phone      ?? null,
            profile_pic:   u.profile_pic ?? a?.profile_pic ?? null,
            attendance: a ? {
              clock_in_time:  a.clock_in_time  ?? null,
              clock_out_time: a.clock_out_time ?? null,
            } : null,
          };
        });
      } catch (_) { /* keep basic list without clock data */ }
    }

    _currentShift = { ...shift, _enrichedAssignments: enriched };
    panel.innerHTML = buildDetailHTML(shift, enriched);
  } catch (e) {
    panel.innerHTML = `
      <div class="card" style="padding:40px;text-align:center;color:var(--red)">
        Failed to load shift — ${escHtml(e.message)}
      </div>`;
  }
}

/* ── Public: close the panel ─────────────────────────────────── */
export function closeShiftDetail() {
  showList();
  _currentShift = null;
}

/* ── Build the full detail HTML ──────────────────────────────── */
function buildDetailHTML(shift, enriched = []) {
  const now            = new Date();
  const isCancelled    = shift.status === 'cancelled';
  const isPast         = !isCancelled && shift.end   && parseUKDate(shift.end)   < now;
  const isOngoing      = !isCancelled && shift.start && parseUKDate(shift.start) <= now && (!shift.end || now <= parseUKDate(shift.end));
  const assigned       = enriched;

  /* Prefer the shift's own uploaded picture; fall back to the location picture
     which the API returns on each assignment item under the 'picture' key */
  const rawPic = shift.picture
    ?? shift.location_picture
    ?? (Array.isArray(shift.assignments) ? shift.assignments[0]?.picture : null);
  const picUrl = rawPic
    ? (rawPic.startsWith('http') ? rawPic : `${API_BASE}/${rawPic}`)
    : null;

  const infoRows = [
    ['Address',    shift.address  || '—'],
    ['Postcode',   shift.postcode || '—'],
    ['Start',      fmtDateTime(shift.start)],
    ['End',        fmtDateTime(shift.end)],
  ];

  return `
    <!-- Back button -->
    <div style="margin-bottom:20px">
      <button class="btn btn-sm" onclick="window.closeShiftDetail()">
        <svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"
             stroke-linecap="round" style="vertical-align:-2px;margin-right:4px">
          <path d="M10 3L5 8l5 5"/>
        </svg>
        Back to shifts
      </button>
    </div>

    <!-- Shift info card -->
    <div class="card" style="margin-bottom:20px;overflow:hidden">
      ${picUrl ? `
      <img src="${escHtml(picUrl)}" alt="${escHtml(shift.place_name || '')}"
           style="width:100%;max-height:260px;object-fit:cover;display:block;border-radius:var(--radius-lg) var(--radius-lg) 0 0;margin-bottom:20px"
           onerror="this.style.display='none'">` : ''}

      <div class="card-header" style="align-items:flex-start;gap:12px;flex-wrap:wrap;${picUrl ? 'border-top:1px solid var(--border);' : ''}">
        <div style="flex:1;min-width:0">
          <div class="card-title" style="font-size:20px">${escHtml(shift.place_name)}</div>
          <div class="card-sub" style="margin-top:4px">${escHtml(shift.company || '')}</div>
        </div>
        <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding-top:2px; margin-top:20px">
          ${shiftStatusPill(shift)}
          ${(!isPast && !isCancelled) ? `<button class="btn btn-sm" onclick="window.openEditShiftModal(${shift.id})">Edit</button>` : ''}
          ${(!isPast && !isCancelled) ? `<button class="btn btn-sm" style="color:var(--red);border-color:#ffcdd2"
                              onclick="window.cancelEntireShift(${shift.id})">Cancel shift</button>` : ''}
        </div>
      </div>

      <div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:16px">
        ${infoRows.map(([label, value]) => `
          <div>
            <div style="font-size:11.5px;font-weight:600;text-transform:uppercase;letter-spacing:.5px;color:var(--text-3);margin-bottom:3px">${label}</div>
            <div style="font-size:14px;color:var(--text)">${escHtml(value)}</div>
          </div>`).join('')}
      </div>
    </div>

    ${(shift.description || shift.notes) ? `
    <!-- Description card -->
    <div class="card" style="margin-bottom:20px">
      <div class="card-header" style="padding-bottom:12px">
        <div class="card-title" style="font-size:15px">Shift notes</div>
      </div>
      <p style="margin:0;font-size:14px;color:var(--text-2);line-height:1.7;white-space:pre-wrap">${escHtml(shift.description || shift.notes)}</p>
    </div>` : ''}

    <!-- Assigned staff card -->
    <div class="card">
      <div class="card-header">
        <div>
          <div class="card-title">Assigned staff</div>
          <div class="card-sub">${assigned.length} member${assigned.length === 1 ? '' : 's'}</div>
        </div>
        ${!isCancelled && !isPast ? `<button class="btn btn-primary btn-sm"
                onclick="window.openAssignModal(${shift.id}, ${JSON.stringify(shift.place_name || '').replace(/"/g, '&quot;')})">
          + Assign staff
        </button>` : (!isCancelled && isPast) ? `<button class="btn btn-primary btn-sm" disabled
                style="opacity:.45;cursor:not-allowed" title="Cannot assign staff to a past shift">
          + Assign staff
        </button>` : ''}
      </div>
      <div id="shift-staff-list">
        ${assigned.length ? buildStaffTableHTML(assigned, shift) : emptyStaffHTML()}
      </div>
    </div>`;
}

function emptyStaffHTML() {
  return `
    <div style="padding:48px;text-align:center">
      <svg width="34" height="34" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.4"
           stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px">
        <circle cx="12" cy="8" r="4"/>
        <path d="M4 20c0-4 3.6-7 8-7s8 3 8 7"/>
      </svg>
      <div style="color:var(--text-3);font-size:15px">No staff assigned yet</div>
      <div style="color:var(--text-3);font-size:13px;margin-top:4px">Use "Assign staff" to add members to this shift</div>
    </div>`;
}

function buildStaffTableHTML(assigned, shift) {
  const endDtParsed = parseUKDate(shift.end);
  const isPast  = endDtParsed ? endDtParsed < new Date() : false;
  const shiftId = Number(shift.id);
  const lat     = parseFloat(shift.latitude)  || 0;
  const lon     = parseFloat(shift.longitude) || 0;

  return `
    <div class="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Staff member</th>
            <th style="text-align:center">Clock in</th>
            <th style="text-align:center">Clock out</th>
            <th style="text-align:center">Status</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          ${assigned.map(u => staffRowHTML(u, shiftId, lat, lon, isPast, shift.end)).join('')}
        </tbody>
      </table>
    </div>`;
}

function staffRowHTML(u, shiftId, lat, lon, isPast, shiftEnd) {
  const att         = u.attendance || null;
  const hasClockIn  = !!att?.clock_in_time;
  const hasClockOut = !!att?.clock_out_time;
  const clockInTime  = hasClockIn  ? fmtClock(att.clock_in_time)  : '—';
  const clockOutTime = hasClockOut ? fmtClock(att.clock_out_time) : '—';

  /* assignment_id needed for clock-in and unassign */
  const assignId = u.assignment_id != null ? Number(u.assignment_id) : null;
  const userId   = Number(u.user_id);
  const safeName    = escHtml(u.full_name || `User #${userId}`);
  const safeNameArg = JSON.stringify(u.full_name || `User #${userId}`).replace(/"/g, '&quot;');

  /* status pill */
  let statusHtml;
  const assignStatus = u.status || u.assignment_status || 'Pending';
  
  if (hasClockIn && hasClockOut)       statusHtml = pill('Completed');
  else if (hasClockIn && isPast)       statusHtml = pill('Missed clock out');
  else if (hasClockIn)                 statusHtml = pill('Ongoing');
  else if (isPast)                     statusHtml = pill('No show');
  else if (assignStatus.toLowerCase() === 'accepted') statusHtml = pill('Accepted');
  else if (assignStatus.toLowerCase() === 'declined') statusHtml = pill('Declined');
  else if (assignStatus.toLowerCase() === 'cancelled') statusHtml = pill('Cancelled');
  else if (assignStatus.toLowerCase() === 'pending')  statusHtml = pill('Pending');
  else                                 statusHtml = pill(assignStatus);

  /* clock-in / clock-out button (only if we have assignment_id and shift isn't past) */
  const _rawName = u.full_name || `User #${userId}`;
  const _nameArg = JSON.stringify(_rawName).replace(/"/g, '&quot;');
  let clockBtn = '';
  if (assignId !== null) {
    if (!hasClockIn && !isPast) {
      clockBtn = `
        <button class="btn btn-sm btn-primary"
                onclick="event.stopPropagation();window.clockInOutStaff(${assignId},${userId},${lat},${lon},${_nameArg},'in')">
          Clock in
        </button>`;
    } else if (hasClockIn && !hasClockOut && !isPast) {
      clockBtn = `
        <button class="btn btn-sm" style="border-color:var(--amber);color:#92400e"
                onclick="event.stopPropagation();window.clockInOutStaff(${assignId},${userId},${lat},${lon},${_nameArg},'out')">
          Clock out
        </button>`;
    } else if (hasClockIn && !hasClockOut && isPast) {
      const withinWindow = shiftEnd && (Date.now() - parseUKDate(shiftEnd).getTime()) <= 3 * 3600 * 1000;
      clockBtn = withinWindow
        ? `<button class="btn btn-sm" style="border-color:var(--amber);color:#92400e"
                onclick="event.stopPropagation();window.clockInOutStaff(${assignId},${userId},${lat},${lon},${_nameArg},'out')">
            Clock out
           </button>`
        : `<button class="btn btn-sm" disabled style="opacity:.4;cursor:not-allowed"
                title="Clock-out window closed (3h after shift end)">Clock out</button>`;
    }
  }

  /* unassign button — pass userId (API expects /shifts/{shiftId}/unassign/{userId}) */
  const unassignBtn = (!hasClockIn && !isPast)
    ? `<button class="btn btn-sm" style="color:var(--red);border-color:#ffcdd2"
               onclick="event.stopPropagation();window.unassignStaffFromShift(${shiftId},${userId},${safeNameArg})">
         Unassign
       </button>`
    : '';

  return `
    <tr>
      <td>
        <div style="display:flex;align-items:center;gap:10px">
          ${avatarDiv(u.full_name)}
          <div>
            <div style="font-weight:600;font-size:14px">${safeName}</div>
          </div>
        </div>
      </td>
      <td style="text-align:center;font-size:13px;color:${hasClockIn ? 'var(--text)' : 'var(--text-3)'}">${clockInTime}</td>
      <td style="text-align:center;font-size:13px;color:${hasClockOut ? 'var(--text)' : 'var(--text-3)'}">${clockOutTime}</td>
      <td style="text-align:center">${statusHtml}</td>
      <td>
        <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
          ${clockBtn}
          ${unassignBtn}
        </div>
      </td>
    </tr>`;
}

/* ── Clock in / out ───────────────────────────────────────────── */
export function clockInOutStaff(assignId, userId, lat, lon, name, direction) {
  const isIn = direction !== 'out';
  showConfirm({
    title:        isIn ? 'Clock in staff' : 'Clock out staff',
    message:      isIn
      ? `Record clock-in for ${name || 'this staff member'} now?`
      : `Record clock-out for ${name || 'this staff member'} now?`,
    confirmLabel: isIn ? 'Clock in' : 'Clock out',
    variant:      isIn ? 'primary' : 'warning',
    async onConfirm() {
      try {
        if (isIn) await clockInJSON(assignId, userId, parseFloat(lat) || 0, parseFloat(lon) || 0);
        else      await clockOutJSON(assignId, userId, parseFloat(lat) || 0, parseFloat(lon) || 0);
        if (_currentShift) await openShiftDetail(_currentShift.id);
      } catch (e) {
        showSuccess('Clock-in failed', e.message || 'Could not clock in this staff member.', 'warning');
      }
    },
  });
}

/* ── Unassign single staff member ─────────────────────────────── */
export function unassignStaffFromShift(shiftId, assignId, staffName) {
  showConfirm({
    title:        'Unassign staff member',
    message:      'This will remove the staff member from the shift. They will be notified.',
    detail:       String(staffName),
    confirmLabel: 'Unassign',
    variant:      'warning',
    onConfirm() {
      unassignStaff(shiftId, assignId)
        .then(() => { if (_currentShift) openShiftDetail(_currentShift.id); })
        .catch(e => showSuccess('Unassign failed', e.message || 'Could not unassign staff.', 'warning'));
    }
  });
}

/* ── Cancel entire shift ─────────────────────────────────────── */
export function cancelEntireShift(shiftId) {
  showConfirm({
    title:        'Cancel entire shift',
    message:      'This will cancel the shift and unassign all staff. They will be notified.',
    confirmLabel: 'Cancel shift',
    variant:      'danger',
    onConfirm() {
      (async () => {
        try {
          await cancelShift(shiftId);
          closeShiftDetail();
          showSuccess('Shift cancelled', 'The shift has been cancelled and all staff unassigned.', 'success');
        } catch (e) {
          showSuccess('Cancellation failed', e.message || 'Could not cancel the shift.', 'warning');
        }
      })();
    }
  });
}
