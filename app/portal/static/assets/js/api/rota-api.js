import { apiFetch } from './client.js';
import { API }      from '../config.js';

/* ── GET /rota/rotas?month=&year= ────────────────────────────────── */
export async function fetchRotasByMonth(month, year) {
  const res = await apiFetch(API.rotasByMonth(month, year));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json(); // flat array: [{ id, name, status, week_start, week_end }]
}

/* ── POST /rota/create-rota ──────────────────────────────────────── */
export async function createRota({ name, week_start, week_end }) {
  const res = await apiFetch(API.rotaCreate, {
    method: 'POST',
    body:   JSON.stringify({ name, week_start, week_end }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json(); // { id, name, status: 'draft', week_start, week_end }
}

/* ── GET /rota/rotas/{id} ────────────────────────────────────────── */
// no-store: this gets re-fetched on the same URL immediately after every
// mutation (add/cancel shift, assign/cancel staff) to pull the fresh state —
// letting the browser's HTTP cache serve a stale response here would make
// those changes appear not to have happened at all.
export async function fetchRotaDetail(id) {
  const res = await apiFetch(API.rotaDetail(id), { cache: 'no-store' });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json(); // { id, name, status, week_start, week_end, locations: [...] }
}

/* ── DELETE /rota/rotas/{id} — draft rotas only ──────────────────── */
export async function deleteRota(rotaId) {
  const res = await apiFetch(API.rotaDeleteDraft(rotaId), { method: 'DELETE', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}

/* ── POST /rota/rotas/{id}/shifts ────────────────────────────────── */
export async function createRotaShift(rotaId, { location_id, description, start, end }) {
  const res = await apiFetch(API.rotaCreateShift(rotaId), {
    method: 'POST',
    body:   JSON.stringify({ location_id, description, start, end }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── DELETE /rota/rota-shifts/{rotaShiftId} ──────────────────────── */
export async function deleteRotaShift(rotaShiftId) {
  const res = await apiFetch(API.rotaDeleteShift(rotaShiftId), { method: 'DELETE', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}

export async function unpublishRota(rotaId) {
  const res = await apiFetch(API.rotaUnpublish(rotaId), { method: 'POST', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}
export async function assignStaffToRotaShift(rotaShiftId, userId) {
  const res = await apiFetch(API.rotaShiftAssignStaff(rotaShiftId), {
    method: 'POST',
    body:   JSON.stringify({ user_id: userId }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ── DELETE /rota/rota-shifts/{rotaShiftId}/staff/{userId} ───────── */
export async function unassignStaffFromRotaShift(rotaShiftId, userId) {
  const res = await apiFetch(API.rotaShiftUnassignStaff(rotaShiftId, userId), { method: 'DELETE', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}

/* ── POST /rota/{id}/publish ──────────────────────────────────────── */
export async function publishRota(rotaId) {
  const res = await apiFetch(API.rotaPublish(rotaId), { method: 'POST', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ══ Published-rota mutations — separate namespace from the draft-rota
   ones above: "cancel" (PATCH) instead of delete, plus a dedicated edit
   endpoint that has no draft-side equivalent. ══════════════════════ */

/* ── POST /rota/published/rotas/{rotaId}/shifts ──────────────────── */
export async function createRotaShiftPublished(rotaId, { location_id, description, start, end }) {
  const res = await apiFetch(API.rotaCreateShiftPublished(rotaId), {
    method: 'POST',
    body:   JSON.stringify({ location_id, description, start, end }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* ── PATCH /rota/published/rota-shifts/{rotaShiftId}/cancel ───────── */
export async function cancelRotaShiftPublished(rotaShiftId) {
  const res = await apiFetch(API.rotaCancelShiftPublished(rotaShiftId), { method: 'PATCH', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}

/* ── PUT /rota/published/rota-shifts/{rotaShiftId} ─────────────────
   Supports updating description, start time, and end time (pure UTC ISO 8601). */
export async function editRotaShiftPublished(rotaShiftId, { description, start, end }) {
  const payload = { description };
  if (start) payload.start = start;
  if (end)   payload.end   = end;
  const res = await apiFetch(API.rotaEditShiftPublished(rotaShiftId), {
    method: 'PUT',
    body:   JSON.stringify(payload),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ── PUT /rota/rota-shifts/{rotaShiftId} (draft/unpublished) ─────── */
export async function editRotaShift(rotaShiftId, { description, start, end }) {
  const payload = { description };
  if (start) payload.start = start;
  if (end)   payload.end   = end;
  const res = await apiFetch(API.rotaEditShift(rotaShiftId), {
    method: 'PUT',
    body:   JSON.stringify(payload),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ── POST /rota/published/rota-shifts/{rotaShiftId}/staff ─────────── */
export async function assignStaffToRotaShiftPublished(rotaShiftId, userId) {
  const res = await apiFetch(API.rotaShiftAssignStaffPublished(rotaShiftId), {
    method: 'POST',
    body:   JSON.stringify({ user_id: userId }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json().catch(() => ({}));
}

/* ── PATCH /rota/published/rota-shifts/{rotaShiftId}/staff/{userId}/cancel ── */
export async function cancelStaffFromRotaShiftPublished(rotaShiftId, userId) {
  const res = await apiFetch(API.rotaShiftCancelStaffPublished(rotaShiftId, userId), { method: 'PATCH', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}
