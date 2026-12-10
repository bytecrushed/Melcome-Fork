import { API }      from '../config.js';
import { apiFetch } from './client.js';

export async function fetchStaffPage(page = 1) {
  const res = await apiFetch(API.staffList(page));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

function _extractStaffItems(d) {
  if (Array.isArray(d))          return d;
  if (Array.isArray(d?.items))   return d.items;
  if (Array.isArray(d?.results)) return d.results;
  if (Array.isArray(d?.data))    return d.data;
  return [];
}

/* ── GET /users/fetch_all_staff?page= (paginated, all pages) ─────── */
export async function fetchAllStaff() {
  const first = await apiFetch(API.staffList(1));
  if (!first.ok) throw new Error(`HTTP ${first.status}`);
  const data  = await first.json();

  let items         = _extractStaffItems(data);
  const pageSize    = data.page_size || items.length || 10;
  const total       = data.total ?? data.count ?? items.length;
  const totalPages  = pageSize > 0 ? Math.ceil(total / pageSize) : 1;

  if (totalPages > 1) {
    const rest = await Promise.all(
      Array.from({ length: totalPages - 1 }, (_, i) =>
        apiFetch(API.staffList(i + 2))
          .then(r => r.ok ? r.json() : null)
          .then(d => d ? _extractStaffItems(d) : [])
          .catch(() => [])
      )
    );
    items = items.concat(...rest);
  }
  return items;
}

export async function fetchPendingStaff() {
  const res = await apiFetch(API.pendingStaff);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchInvitedStaff() {
  const res = await apiFetch(API.invitedStaff);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchStaffByStatus(status) {
  const res = await apiFetch(API.staffByStatus(status));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchUserById(id) {
  const res = await apiFetch(API.fetchUser(id));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function updateStaffStatus(id, profileStatus, reason = '') {
  const res = await apiFetch(API.updateStatus(id, profileStatus, reason), { method: 'PATCH' });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

export async function updateStaffProfile(id, formData) {
  const res = await apiFetch(API.updateStaff(id), {
    method: 'PUT',
    body:   formData,   // FormData — client.js auto-skips Content-Type so multipart boundary is set by browser
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

export async function fetchProfilePicUrl(id) {
  try {
    const res = await apiFetch(API.profilePic(id));
    if (!res.ok) return null;
    const blob = await res.blob();
    return URL.createObjectURL(blob);
  } catch {
    return null;
  }
}

export async function downloadDocument(field, userId) {
  const res = await apiFetch(API.downloadDoc(field, userId));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const blob = await res.blob();
  return URL.createObjectURL(blob);
}

export async function fetchStatusHistory(id) {
  const res = await apiFetch(API.statusHistory(id));
  if (!res.ok) return [];
  return res.json();
}

export async function verifyStaff(id, payload) {
  const res = await apiFetch(API.verifyUser(id), {
    method:  'PUT',
    headers: { 'Content-Type': 'application/json' },
    body:    JSON.stringify(payload)
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

export async function fetchUsersByName(name, page = 1) {
  const res = await apiFetch(API.nameSearch(name, page));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json(); // { total, page, page_size, has_next, items[] }
}

export async function createUser(email) {
  const res = await apiFetch(API.createUser, {
    method:  'POST',
    headers: { 'Content-Type': 'application/json' },
    body:    JSON.stringify({ email })
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

export async function createUserManual(email) {
  const res = await apiFetch(API.createUserManual, {
    method:  'POST',
    headers: { 'Content-Type': 'application/json' },
    body:    JSON.stringify({ email })
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}
