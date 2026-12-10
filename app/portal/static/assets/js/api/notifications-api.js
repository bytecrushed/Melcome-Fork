import { API, API_BASE } from '../config.js';
import { apiFetch }      from './client.js';

export async function fetchNotifications(page = 1) {
  const res = await apiFetch(API.myNotifications(page));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
  /* { notifications:[{id,title,body,is_read,created_at,created_at_human}],
       unread_count, page, limit, has_more } */
}

export async function markNotificationRead(id) {
  const res = await apiFetch(API.readNotification(id), { method: 'PATCH' });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function markAllNotificationsRead() {
  const res = await apiFetch(API.readAllNotifications, { method: 'PATCH' });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function sendNotification({ title, message, staff_ids, allStaff = false }) {
  const res = await apiFetch(allStaff ? API.sendNotificationToAll : API.sendNotification, {
    method:  'POST',
    headers: { 'Content-Type': 'application/json' },
    body:    JSON.stringify(allStaff ? { title, message } : { title, message, staff_ids }),
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return res.json();
}

/* WebSocket URL — ws(s)://host/ws/admin/{userId}?token=JWT */
export function getWsUrl(userId, token) {
  const base = API_BASE.replace(/^http/, 'ws');
  const url  = `${base}${API.wsAdmin(userId)}`;
  return token ? `${url}?token=${token}` : url;
}
