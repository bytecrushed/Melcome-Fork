import { fetchNotifications, markNotificationRead,
         markAllNotificationsRead }           from '../api/notifications-api.js';
import { buildPagination }                   from '../utils.js';
import { showSuccess }                       from '../ui.js';

let _page = 1;
let _searchQ = '';
let _statusFilter = 'all';
let _lastRenderedData = null;
const _notificationCache = new Map();
const _notificationRequests = new Map();
const _liveNotifications = new Map();
let _dataGeneration = 0;

function wireNotifFilters() {
  const searchEl = document.getElementById('notif-search');
  if (searchEl && !searchEl.dataset.wired) {
    searchEl.dataset.wired = '1';
    searchEl.value = _searchQ;
    searchEl.addEventListener('input', () => {
      _searchQ = searchEl.value.trim();
      if (_lastRenderedData) renderList(_lastRenderedData);
    });
  }
  const statusEl = document.getElementById('notif-status-filter');
  if (statusEl && !statusEl.dataset.wired) {
    statusEl.dataset.wired = '1';
    statusEl.value = _statusFilter;
    statusEl.addEventListener('change', () => {
      _statusFilter = statusEl.value;
      if (_lastRenderedData) renderList(_lastRenderedData);
    });
  }
}

/* ── Update topbar notification badge ─────────────────────────── */
export function updateNotifBadge(count) {
  const badges = document.querySelectorAll('.nav-badge, .notif-badge');
  badges.forEach(b => {
    b.textContent = count > 0 ? (count > 99 ? '99+' : count) : '';
    b.style.display = count > 0 ? '' : 'none';
  });
}

/* ── Fetch + render notifications ────────────────────────────── */
export async function renderNotifications() {
  const list = document.getElementById('notif-list');
  if (!list) return;
  wireNotifFilters();

  const page = _page;
  const generation = _dataGeneration;
  const cached = _notificationCache.get(page);
  if (cached) {
    renderList(cached, list);
  } else {
    list.setAttribute('aria-busy', 'true');
    list.innerHTML = Array.from({ length: 4 }, () => `
      <div class="notif-item notif-loading-item" aria-hidden="true">
        <div class="sk sk-icon" style="width:38px;height:38px;border-radius:12px"></div>
        <div class="notif-loading-lines">
          <div class="sk sk-text" style="width:82%;height:16px"></div>
          <div class="sk sk-text" style="width:64%;height:16px"></div>
          <div class="sk sk-text-sm" style="width:28%;height:12px"></div>
        </div>
      </div>`).join('');
  }

  let request = _notificationRequests.get(page);
  if (!request) {
    request = fetchNotifications(page);
    _notificationRequests.set(page, request);
  }
  try {
    const response = await request;
    if (document.getElementById('notif-list') !== list || _page !== page
      || _dataGeneration !== generation) return;

    const data = mergeLiveNotifications(response);
    const previous = _notificationCache.get(page);
    _notificationCache.set(page, data);
    if (!previous || JSON.stringify(previous) !== JSON.stringify(data)) {
      renderList(data, list);
    }
  } catch {
    if (document.getElementById('notif-list') !== list || _page !== page
      || _dataGeneration !== generation) return;
    const hasCachedData = _notificationCache.has(page);
    if (!hasCachedData && _liveNotifications.size === 0) list.replaceChildren();
    showLoadError(list, hasCachedData || _liveNotifications.size > 0);
    list.setAttribute('aria-busy', 'false');
  } finally {
    if (_notificationRequests.get(page) === request) {
      _notificationRequests.delete(page);
    }
  }
}

function mergeLiveNotifications(data) {
  const notifications = data.notifications || [];
  const receivedIds = new Set(notifications.map(n => String(n.id)));
  receivedIds.forEach(id => _liveNotifications.delete(id));

  if (Number(data.page ?? _page) !== 1) return data;

  const unseen = [..._liveNotifications.entries()]
    .filter(([id]) => !receivedIds.has(id))
    .map(([, notification]) => notification);
  if (unseen.length === 0) return data;

  const limit = data.limit || 20;
  return {
    ...data,
    notifications: [...unseen, ...notifications].slice(0, limit),
    unread_count: (data.unread_count || 0) + unseen.length
  };
}

function showLoadError(list, hasCachedData) {
  let error = list.querySelector('.notif-load-error');
  if (!error) {
    error = document.createElement('div');
    error.className = 'notif-load-error';
    error.setAttribute('role', 'status');
    const message = document.createElement('span');
    const retry = document.createElement('button');
    retry.className = 'btn btn-sm';
    retry.textContent = 'Try again';
    retry.addEventListener('click', () => renderNotifications());
    error.append(message, retry);
    list.prepend(error);
  }
  error.querySelector('span').textContent = hasCachedData
    ? 'Could not refresh notifications. Showing saved results.'
    : 'Could not load notifications.';
}

function renderList(data, list = document.getElementById('notif-list')) {
  if (!list) return;
  _lastRenderedData = data;
  list.setAttribute('aria-busy', 'false');
  list.querySelector('.notif-load-error')?.remove();
  const allItems = data.notifications || [];
  const q = _searchQ.toLowerCase();
  const items = allItems.filter(n => {
    if (_statusFilter === 'unread' && n.is_read) return false;
    if (_statusFilter === 'read' && !n.is_read) return false;
    if (q) {
      const hit = (n.title || '').toLowerCase().includes(q)
        || (n.body || '').toLowerCase().includes(q);
      if (!hit) return false;
    }
    return true;
  });
  const unread  = data.unread_count  ?? 0;

  /* update sub-label */
  const label = document.getElementById('notif-unread-label');
  if (label) label.textContent = unread > 0 ? `${unread} unread` : 'All caught up';

  /* update bell badge */
  updateNotifBadge(unread);

  /* mark-all button */
  const btn = document.getElementById('mark-all-read-btn');
  if (btn) { btn.disabled = unread === 0; btn.style.opacity = unread === 0 ? '.4' : '1'; }

  if (items.length === 0) {
    const hasFilters = !!_searchQ || _statusFilter !== 'all';
    list.innerHTML = `
      <div class="notif-empty-state" style="padding:60px 0;text-align:center;color:var(--text-3)">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.2" style="margin-bottom:12px;opacity:.4"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
        <div style="font-size:15px;font-weight:500">${hasFilters ? 'No notifications match these filters' : 'No notifications'}</div>
      </div>`;
    buildPagination('notif-pg-btns', null, 1, 0, 20, () => {});
    return;
  }

  list.innerHTML = items.map(n => notifItemHTML(n)).join('');

  /* click to mark as read */
  list.querySelectorAll('.notif-item[data-id]').forEach(el => {
    el.addEventListener('click', () => handleMarkRead(parseInt(el.dataset.id), el));
  });

  const totalItems = (data.page || _page) * data.limit + (data.has_more ? 1 : 0);
  buildPagination('notif-pg-btns', null, _page, totalItems, data.limit,
    p => { _page = p; renderNotifications(); });
}

/* ── Notification item HTML ──────────────────────────────────── */
function escapeHTML(value) {
  return String(value ?? '').replace(/[&<>"']/g, char => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
  })[char]);
}

function notifItemHTML(n) {
  return `
    <div class="notif-item${n.is_read ? '' : ' notif-unread'}" data-id="${escapeHTML(n.id)}"
         style="cursor:${n.is_read ? 'default' : 'pointer'}">
      <div class="notif-icon">
        <svg width="18" height="18" viewBox="0 0 16 16" fill="none" stroke="#038992" stroke-width="1.5">
          <path d="M8 1.5a5 5 0 0 1 5 5v3l1 2H2l1-2V6.5a5 5 0 0 1 5-5z"/>
          <path d="M6.5 13.5a1.5 1.5 0 0 0 3 0"/>
        </svg>
      </div>
      <div style="flex:1;min-width:0">
        <div class="notif-text" style="font-weight:${n.is_read ? '400' : '600'}">${escapeHTML(n.title)}</div>
        <div class="notif-body">${escapeHTML(n.body)}</div>
        <div class="notif-time">${escapeHTML(n.created_at_human || n.created_at)}</div>
      </div>
    </div>`;
}

/* ── Mark single as read ─────────────────────────────────────── */
async function handleMarkRead(id, el) {
  if (el.dataset.read === 'true') return;
  try {
    await markNotificationRead(id);
    _dataGeneration++;
    _notificationRequests.clear();
    _liveNotifications.delete(String(id));
    el.dataset.read = 'true';
    el.classList.remove('notif-unread');
    el.style.cursor = 'default';
    el.querySelector('.notif-text').style.fontWeight = '400';
    const currentCount = _notificationCache.get(_page)?.unread_count
      ?? parseInt(document.querySelector('.notif-badge')?.textContent || '0');
    const newCount = Math.max(0, currentCount - 1);
    for (const [page, data] of _notificationCache) {
      const notifications = data.notifications.map(notification =>
        String(notification.id) === String(id)
          ? { ...notification, is_read: true }
          : notification
      );
      _notificationCache.set(page, {
        ...data,
        notifications,
        unread_count: newCount
      });
    }
    updateNotifBadge(newCount);
    const label = document.getElementById('notif-unread-label');
    if (label) label.textContent = newCount > 0 ? `${newCount} unread` : 'All caught up';
  } catch (e) {
    showSuccess('Could not mark notification read', e.message || 'Please try again.', 'warning');
  }
}

/* ── Prepend a live WS notification to the drawer / cache ────── */
export function prependNotification(notif) {
  const notification = { ...notif, is_read: false };
  const id = notification.id;
  if (id != null) {
    const key = String(id);
    _liveNotifications.set(key, notification);
    if (_liveNotifications.size > 100) {
      _liveNotifications.delete(_liveNotifications.keys().next().value);
    }
  }

  if (_page === 1 && id != null) {
    const cached = _notificationCache.get(1);
    if (cached) {
      _notificationCache.set(1, {
        ...cached,
        notifications: [
          notification,
          ...cached.notifications.filter(item => String(item.id) !== String(id))
        ].slice(0, cached.limit || 20),
        unread_count: (cached.unread_count || 0) + 1
      });
    }
  }

  const drawer = document.getElementById('notif-drawer');
  const list   = document.getElementById('notif-list');
  if (!list || (drawer && !drawer.classList.contains('open'))) return;

  if (list.querySelector('.notif-empty-state')) list.replaceChildren();
  const html = notifItemHTML(notification);
  list.insertAdjacentHTML('afterbegin', html);

  /* Wire the mark-as-read click handler on the new item */
  const newEl = list.firstElementChild;
  if (newEl?.dataset?.id) {
    newEl.addEventListener('click', () => handleMarkRead(parseInt(newEl.dataset.id), newEl));
  }

  /* Sync the unread label with the badge (already bumped by WS handler) */
  const newCount = parseInt(document.querySelector('.notif-badge')?.textContent || '0') || 0;
  const label = document.getElementById('notif-unread-label');
  if (label) label.textContent = newCount > 0 ? `${newCount} unread` : 'All caught up';

  /* Re-enable mark-all button */
  const btn = document.getElementById('mark-all-read-btn');
  if (btn) { btn.disabled = false; btn.style.opacity = '1'; }
}

/* ── Mark all as read ────────────────────────────────────────── */
window.markAllRead = async function () {
  const btn = document.getElementById('mark-all-read-btn');
  if (btn) { btn.textContent = 'Marking…'; btn.disabled = true; }
  try {
    await markAllNotificationsRead();
    _dataGeneration++;
    _notificationRequests.clear();
    updateNotifBadge(0);
    _page = 1;
    _liveNotifications.clear();
    for (const [page, data] of _notificationCache) {
      _notificationCache.set(page, {
        ...data,
        unread_count: 0,
        notifications: data.notifications.map(notification => ({ ...notification, is_read: true }))
      });
    }
    await renderNotifications(); // await so renderList finishes before resetting text
    /* renderList handles disabled/opacity based on unread count — just reset the label */
    const b = document.getElementById('mark-all-read-btn');
    if (b) b.textContent = 'Mark all read';
    showSuccess('All caught up!', 'All notifications marked as read.', 'success');
  } catch (e) {
    showSuccess('Error', e.message || 'Failed to mark all as read.', 'warning');
    const b = document.getElementById('mark-all-read-btn');
    if (b) { b.textContent = 'Mark all read'; b.disabled = false; b.style.opacity = '1'; }
  }
};
