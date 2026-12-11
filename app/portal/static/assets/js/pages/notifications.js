import { fetchNotifications, markNotificationRead,
         markAllNotificationsRead }           from '../api/notifications-api.js';
import { buildPagination }                   from '../utils.js';
import { showSuccess }                       from '../ui.js';

let _page = 1;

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

  list.innerHTML = `<div style="padding:40px;text-align:center;color:var(--text-3);font-size:14px">Loading…</div>`;

  try {
    const data = await fetchNotifications(_page);
    renderList(data);
  } catch (e) {
    list.innerHTML = `<div style="padding:40px;text-align:center;color:var(--red);font-size:14px">Failed to load — ${e.message}</div>`;
  }
}

function renderList(data) {
  const list    = document.getElementById('notif-list');
  const items   = data.notifications || [];
  const unread  = data.unread_count  ?? 0;
  const hasMore = data.has_more;

  /* update sub-label */
  const label = document.getElementById('notif-unread-label');
  if (label) label.textContent = unread > 0 ? `${unread} unread` : 'All caught up';

  /* update bell badge */
  updateNotifBadge(unread);

  /* mark-all button */
  const btn = document.getElementById('mark-all-read-btn');
  if (btn) { btn.disabled = unread === 0; btn.style.opacity = unread === 0 ? '.4' : '1'; }

  if (items.length === 0) {
    list.innerHTML = `
      <div style="padding:60px 0;text-align:center;color:var(--text-3)">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.2" style="margin-bottom:12px;opacity:.4"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
        <div style="font-size:15px;font-weight:500">No notifications</div>
      </div>`;
    buildPagination('notif-pg-btns', null, 1, 0, 20, () => {});
    return;
  }

  list.innerHTML = items.map(n => notifItemHTML(n)).join('');

  /* click to mark as read */
  list.querySelectorAll('.notif-item[data-id]').forEach(el => {
    el.addEventListener('click', () => handleMarkRead(parseInt(el.dataset.id), el));
  });

  buildPagination('notif-pg-btns', null, _page, data.page * data.limit, data.limit,
    p => { _page = p; renderNotifications(); });
}

/* ── Notification item HTML ──────────────────────────────────── */
function notifItemHTML(n) {
  return `
    <div class="notif-item${n.is_read ? '' : ' notif-unread'}" data-id="${n.id}"
         style="cursor:${n.is_read ? 'default' : 'pointer'}">
      <div class="notif-icon">
        <svg width="18" height="18" viewBox="0 0 16 16" fill="none" stroke="#038992" stroke-width="1.5">
          <path d="M8 1.5a5 5 0 0 1 5 5v3l1 2H2l1-2V6.5a5 5 0 0 1 5-5z"/>
          <path d="M6.5 13.5a1.5 1.5 0 0 0 3 0"/>
        </svg>
      </div>
      <div style="flex:1;min-width:0">
        <div class="notif-text" style="font-weight:${n.is_read ? '400' : '600'}">${n.title}</div>
        <div style="font-size:13px;color:var(--text-2);margin-top:2px">${n.body}</div>
        <div class="notif-time">${n.created_at_human || n.created_at}</div>
      </div>
      ${!n.is_read ? '<div class="unread-dot"></div>' : ''}
    </div>`;
}

/* ── Mark single as read ─────────────────────────────────────── */
async function handleMarkRead(id, el) {
  if (el.dataset.read === 'true') return;
  try {
    await markNotificationRead(id);
    el.dataset.read = 'true';
    el.classList.remove('notif-unread');
    el.style.cursor = 'default';
    el.querySelector('.unread-dot')?.remove();
    el.querySelector('.notif-text').style.fontWeight = '400';
    /* decrement badge */
    const cur = parseInt(document.querySelector('.notif-badge')?.textContent || '0');
    if (cur > 0) updateNotifBadge(cur - 1);
    const label = document.getElementById('notif-unread-label');
    if (label) {
      const newCount = Math.max(0, cur - 1);
      label.textContent = newCount > 0 ? `${newCount} unread` : 'All caught up';
    }
  } catch { /* silent fail */ }
}

/* ── Prepend a live WS notification to the open page ─────────── */
export function prependNotification(notif) {
  const list = document.getElementById('notif-list');
  if (!list) return; /* notifications page not currently open */

  /* Remove empty-state placeholder if present */
  if (list.querySelector('svg')) list.innerHTML = '';

  /* Build and inject the new item at the top */
  const html = notifItemHTML({ ...notif, is_read: false });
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
    updateNotifBadge(0);
    _page = 1;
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
