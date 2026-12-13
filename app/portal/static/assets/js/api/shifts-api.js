import { apiFetch } from './client.js';
import { API }      from '../config.js';

/* ── GET /shifts/admin/shifts?shift_date=YYYY-MM-DD ─────────────── */
export async function fetchShiftsByDate(dateStr, page = 1, pageSize = 10) {
  const res = await apiFetch(API.shiftsByDate(dateStr, page, pageSize));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── GET /shifts/admin/{id} ─────────────────────────────────────── */
export async function fetchShiftDetail(id) {
  const res = await apiFetch(API.shiftDetail(id));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── GET /all_assigned_pending ──────────────────────────────────── */
export async function fetchAllAssignedPending() {
  const res = await apiFetch(API.allAssignedPending);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const data = await res.json();
  if (Array.isArray(data)) return data;
  return data.items ?? data.results ?? data.assignments ?? data.data ?? [];
}

/* ── GET /shifts/admin/staff/{id}/calendar?start=&end= ──────────── */
export async function fetchStaffCalendar(staffId, startDate, endDate) {
  const res = await apiFetch(API.staffCalendar(staffId, startDate, endDate));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── GET /shifts/staff/{id}/calendar?start=&end= ─────────────────── */
export async function fetchStaffScheduleCalendar(staffId, startDate, endDate) {
  const res = await apiFetch(API.staffScheduleCalendar(staffId, startDate, endDate));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}


/* ── GET /shifts/admin/base_shifts ─────────────────────────────── */
export async function fetchBaseShifts() {
  const res = await apiFetch(API.baseShifts);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const data = await res.json();
  /* Response uses base_shifts[] with shift_id — normalise to id for consistency */
  const items = (Array.isArray(data.base_shifts) ? data.base_shifts : [])
    .map(s => ({ ...s, id: s.shift_id }));
  return { items, total: data.total ?? items.length };
}

/* ── POST /shifts/shift_create ──────────────────────────────────── */
export async function createShift(payload) {
  const res = await apiFetch(API.createShift, {
    method: 'POST',
    body:   JSON.stringify(payload),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── PUT /shifts/admin/edit_shift/{id} ──────────────────────────── */
export async function editShift(id, payload) {
  const res = await apiFetch(API.editShift(id), {
    method: 'PUT',
    body:   JSON.stringify(payload),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── POST /shifts/assign_shifts ─────────────────────────────────── */
export async function assignStaff(shiftId, staffIds) {
  const res = await apiFetch(API.assignShifts, {
    method: 'POST',
    body:   JSON.stringify({ shift_id: shiftId, staff_ids: staffIds }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── PATCH /shifts/{shiftId}/unassign/{userId} ──────────────────── */
export async function unassignStaff(shiftId, userId) {
  const res = await apiFetch(API.unassignStaff(shiftId, userId), {
    method: 'PATCH',
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ── GET /shifts/{id}/users_not_assigned ────────────────────────── */
export async function fetchUnassignedStaff(shiftId, page = 1, pageSize = 20) {
  const res = await apiFetch(API.usersNotAssigned(shiftId, page, pageSize));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── GET /shifts/all_assigned_by_date?shift_date=YYYY-MM-DD ────────── */
export async function fetchAssignmentsByDate(dateStr, page = 1, pageSize = 50) {
  const res = await apiFetch(API.allAssignedByDate(dateStr, page, pageSize));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── GET /shifts/admin/{shiftId}/{assignmentId} ─────────────────── */
export async function fetchAssignmentDetail(shiftId, assignId) {
  const res = await apiFetch(API.assignmentDetail(shiftId, assignId));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

/* ── POST /shifts/clock-in (FormData) — used by shift detail ────── */
export async function clockInOut(assignId, userId, lat, lon) {
  const fd = new FormData();
  fd.append('assign_id', assignId);
  fd.append('user_id',   userId);
  fd.append('guard_lat', lat);
  fd.append('guard_lon', lon);
  const res = await apiFetch(API.clockIn, { method: 'POST', headers: {}, body: fd });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── POST /shifts/admin/staff-clock-in (FormData) */
export async function clockInJSON(assignId, userId, lat, lon) {
  const fd = new FormData();
  fd.append('assign_id', assignId);
  fd.append('user_id',     userId);
  fd.append('guard_lat',   lat);
  fd.append('guard_lon',   lon);
  const res = await apiFetch(API.clockIn, { method: 'POST', body: fd });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── POST /shifts/admin/staff-clock-out (FormData) */
export async function clockOutJSON(assignId, userId, lat, lon) {
  const fd = new FormData();
  fd.append('assign_id', assignId);
  fd.append('user_id',     userId);
  fd.append('guard_lat',   lat);
  fd.append('guard_lon',   lon);
  const res = await apiFetch(API.clockOut, { method: 'POST', body: fd });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── POST /attendance/shifts/admin/staff-clock-in ───────────────── */
export async function adminClockIn(assignId, userId, lat, lon) {
  const res = await apiFetch(API.adminClockIn, {
    method: 'POST',
    body:   JSON.stringify({ assign_id: assignId, user_id: userId, guard_lat: lat, guard_lon: lon }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── POST /attendance/shifts/admin/staff-clock-out ──────────────── */
export async function adminClockOut(assignId, userId, lat, lon) {
  const res = await apiFetch(API.adminClockOut, {
    method: 'POST',
    body:   JSON.stringify({ assign_id: assignId, user_id: userId, guard_lat: lat, guard_lon: lon }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── PUT /shifts/admin/attendance/{assignId} ───────────────────── */
export async function setAdminAttendance(assignId, clockInIso, clockOutIso) {
  const res = await apiFetch(API.adminAttendance(assignId), {
    method: 'PUT',
    body:   JSON.stringify({
      clock_in_time:  clockInIso || null,
      clock_out_time: clockOutIso || null,
    }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── PATCH /shifts/{id}/admin-cancel ────────────────────────────── */
export async function cancelShift(shiftId) {
  const res = await apiFetch(API.cancelShift(shiftId), { method: 'PATCH' });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}
