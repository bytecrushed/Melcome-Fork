import { apiFetch, getAccessToken, setForceLogoutHandler } from '../assets/js/api/client.js';
import { getSession, logout } from '../assets/js/auth.js';
import { renderProfileForm, wireProfileForm, EDITABLE_STATUSES } from './profile-form.js';

const $view = document.getElementById('s-view');
const TZ = 'Europe/London';

/* ── helpers ─────────────────────────────────────────────────── */
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

/* The API returns naive timestamps in UTC. */
function parseDt(s) {
  if (!s) return null;
  const str = String(s).replace(' ', 'T');
  const d = new Date(/[zZ]$|[+-]\d{2}:?\d{2}$/.test(str) ? str : str + 'Z');
  return isNaN(d) ? null : d;
}
const fmtTime = (d) => d ? d.toLocaleTimeString('en-GB', { timeZone: TZ, hour: '2-digit', minute: '2-digit' }) : '—';
const fmtDay = (d) => d ? d.toLocaleDateString('en-GB', { timeZone: TZ, weekday: 'short', day: 'numeric', month: 'short' }) : '';
const ukDate = (d = new Date()) => d.toLocaleDateString('en-CA', { timeZone: TZ }); // YYYY-MM-DD
function addDays(iso, n) { const d = new Date(iso + 'T12:00:00Z'); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); }
function mondayOf(iso) { const d = new Date(iso + 'T12:00:00Z'); const wd = (d.getUTCDay() + 6) % 7; return addDays(iso, -wd); }
function hours(a, b) { return a && b ? Math.max(0, (b - a) / 36e5).toFixed(1) + ' h' : '—'; }

let toastTimer;
function toast(msg, isErr = false) {
  const t = document.getElementById('s-toast');
  t.textContent = msg; t.className = 's-toast' + (isErr ? ' err' : ''); t.hidden = false;
  clearTimeout(toastTimer); toastTimer = setTimeout(() => { t.hidden = true; }, 3500);
}

async function api(path, opts) {
  const res = await apiFetch(path, opts);
  let body = null;
  try { body = await res.json(); } catch { /* empty body */ }
  if (!res.ok) {
    const d = body?.detail;
    throw new Error(typeof d === 'string' ? d : 'Something went wrong. Please try again.');
  }
  return body;
}

const PILL_CLASS = {
  accepted: 'pill-green',
  completed: 'pill-green',
  confirmed: 'pill-green',
  pending: 'pill-amber',
  reviewing: 'pill-amber',
  ongoing: 'pill-blue',
  declined: 'pill-red',
  rejected: 'pill-red',
  cancelled: 'pill-red',
  missed: 'pill-red',
  incomplete: 'pill-red',
};

function pill(status) {
  const s = String(status || 'pending').toLowerCase();
  const cls = PILL_CLASS[s] || 'pill-gray';
  return `<span class="pill ${cls}">${esc(s)}</span>`;
}

function shiftCard(s, href) {
  const start = parseDt(s.start), end = parseDt(s.end);
  const status = s.attendance_status === 'ongoing' ? 'ongoing' : (s.status || 'pending');
  return `<a class="record-tile" href="${href}" style="text-decoration:none;color:inherit">
    <div class="record-tile-head">
      <div class="record-tile-identity">
        <div class="record-tile-title">${esc(s.place_name || s.postcode)}</div>
        <div class="record-tile-sub">${fmtDay(start)} · ${fmtTime(start)}–${fmtTime(end)}</div>
      </div>
      ${pill(status)}
    </div>
    <div class="record-tile-meta">
      <div class="record-tile-row"><span class="record-tile-label">Company</span><span class="record-tile-val">${esc(s.company || '—')}</span></div>
      <div class="record-tile-row"><span class="record-tile-label">Postcode</span><span class="record-tile-val">${esc(s.postcode || '—')}</span></div>
    </div>
  </a>`;
}

/* ── geolocation ─────────────────────────────────────────────── */
function getPosition() {
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) return reject(new Error('Location is not supported by this browser.'));
    navigator.geolocation.getCurrentPosition(resolve, (err) => {
      reject(new Error(err.code === 1
        ? 'Location permission denied. Allow location access in your browser settings to clock in or out.'
        : 'Could not get your location. Please try again.'));
    }, { enableHighAccuracy: true, timeout: 20000, maximumAge: 0 });
  });
}

/* ── pages ───────────────────────────────────────────────────── */
const session = getSession();

async function pageHome() {
  const today = ukDate();
  const [todays, tomorrows, me] = await Promise.all([
    api(`/shifts/my_shifts_by_date?shift_date=${today}`),
    api(`/shifts/my_shifts_by_date?shift_date=${addDays(today, 1)}`),
    api(`/users/fetch_user/${session.user_id}`).catch(() => null),
  ]);
  const first = (session.full_name || '').split(' ')[0];
  const live = (a) => a.filter((s) => s.status !== 'cancelled').sort((x, y) => parseDt(x.start) - parseDt(y.start));
  const ps = me?.user?.profile_status;
  const notice = ps && ps !== 'confirmed'
    ? `<div class="s-note">Your profile status is <b>${esc(ps)}</b>.${EDITABLE_STATUSES.has(ps)
      ? ` <a href="#complete-profile">${ps === 'incomplete' ? 'Fix the rejected items' : 'Complete your profile'} ›</a>`
      : ' It is being reviewed by your administrator.'}</div>` : '';
  const list = (a, empty) => a.length
    ? `<div class="tile-grid">${a.map((s) => shiftCard(s, `#shift/${s.id}`)).join('')}</div>`
    : `<div class="card"><div class="tile-empty" style="padding:18px">${empty}</div></div>`;
  return `<div class="s-wrap">
    <div class="s-page-head"><h2>Hello${first ? ', ' + esc(first) : ''}</h2></div>
    ${notice}
    <div class="s-section-label">Today</div>${list(live(todays), 'No shifts scheduled today')}
    <div class="s-section-label">Tomorrow</div>${list(live(tomorrows), 'No shifts scheduled tomorrow')}
  </div>`;
}

let weekStart = mondayOf(ukDate());
async function pageSchedule() {
  const end = addDays(weekStart, 6);
  const rows = await api(`/shifts/my_shifts_range?start=${weekStart}&end=${end}`);
  const byDay = {};
  rows.filter((r) => r.status !== 'cancelled').reverse().forEach((r) => { (byDay[ukDate(parseDt(r.start))] ||= []).push(r); });
  const today = ukDate();
  let days = '';
  for (let i = 0; i < 7; i++) {
    const d = addDays(weekStart, i);
    const label = new Date(d + 'T12:00:00Z').toLocaleDateString('en-GB', { timeZone: 'UTC', weekday: 'long', day: 'numeric', month: 'short' });
    days += `<div class="s-day ${d === today ? 'today' : ''}">${label}</div>` +
      (byDay[d]
        ? `<div class="tile-grid">${byDay[d].map((s) => shiftCard(s, `#shift/${s.id}`)).join('')}</div>`
        : '<div class="card" style="padding:12px 16px;color:var(--text-3);font-size:13px">No shifts</div>');
  }
  const range = `${new Date(weekStart + 'T12:00:00Z').toLocaleDateString('en-GB', { timeZone: 'UTC', day: 'numeric', month: 'short' })} – ${new Date(end + 'T12:00:00Z').toLocaleDateString('en-GB', { timeZone: 'UTC', day: 'numeric', month: 'short' })}`;
  return `<div class="s-wrap">
    <div class="s-page-head">
      <h2>Schedule</h2>
      <div class="s-week">
        <button type="button" class="btn btn-sm" data-week="-1" aria-label="Previous week">‹</button>
        <b>${range}</b>
        <button type="button" class="btn btn-sm" data-week="1" aria-label="Next week">›</button>
      </div>
    </div>
    ${days}
  </div>`;
}

async function pageShift(id) {
  const d = await api(`/shifts/my_shift_detail?shift_id=${encodeURIComponent(id)}`);
  const start = parseDt(d.start), end = parseDt(d.end);
  const att = d.user_attendance;
  const response = d.response;
  const ci = parseDt(att?.clock_in_time), co = parseDt(att?.clock_out_time);
  let actions = '';
  if (response === 'cancelled') {
    actions = '<div class="s-note">This shift has been cancelled.</div>';
  } else if (response === 'pending' || response === 'declined') {
    actions = `<div class="s-btns">
      <button class="btn btn-primary" data-respond="accepted">Accept shift</button>
      ${response === 'pending' ? '<button class="btn btn-danger" data-respond="declined">Decline shift</button>' : ''}</div>`;
  } else if (!att) {
    actions = `${d.face_validation ? `<div class="form-group" style="margin-top:12px"><label for="s-face">Selfie (required for this shift)</label><input type="file" id="s-face" accept="image/*" capture="user"></div>` : ''}
      <div class="s-btns"><button class="btn btn-primary" data-clock="in">Clock in</button></div>`;
  } else if (att.status === 'ongoing') {
    actions = '<div class="s-btns"><button class="btn btn-primary" data-clock="out">Clock out</button></div>';
  }
  const people = (d.assigned_users || []).filter((u) => u.user_id !== session.user_id)
    .map((u) => `<div class="s-kv"><span>${esc(u.full_name)}</span><span>${u.phone ? `<a href="tel:${esc(u.phone)}" style="color:var(--g)">${esc(u.phone)}</a>` : '—'}</span></div>`).join('');
  const maps = d.latitude && d.longitude
    ? `<a href="https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(d.latitude + ',' + d.longitude)}" target="_blank" rel="noopener" style="color:var(--g);font-weight:600">Open in Maps</a>` : '';
  return `<div class="s-wrap">
    <a class="s-back" href="#schedule">‹ Back to schedule</a>
    <div class="card">
      <div class="card-header">
        <div>
          <div class="card-title">${esc(d.place_name)}</div>
          <div class="card-sub">${fmtDay(start)} · ${fmtTime(start)} – ${fmtTime(end)}</div>
        </div>
        ${pill(att?.status === 'ongoing' ? 'ongoing' : response)}
      </div>
      <div class="s-kv"><span>Company</span><span>${esc(d.company || '—')}</span></div>
      <div class="s-kv"><span>Address</span><span>${esc([d.address, d.postcode].filter(Boolean).join(', '))}${maps ? `<br>${maps}` : ''}</span></div>
      ${d.description ? `<div class="s-kv"><span>Notes</span><span>${esc(d.description)}</span></div>` : ''}
      ${att ? `<div class="s-kv"><span>Clocked in</span><span>${fmtTime(ci)}</span></div>
      <div class="s-kv"><span>Clocked out</span><span>${fmtTime(co)}</span></div>
      <div class="s-kv"><span>Hours</span><span>${hours(ci, co)}</span></div>` : ''}
      ${actions}
    </div>
    ${people ? `<div class="s-section-label">Working with</div><div class="card">${people}</div>` : ''}
  </div>`;
}

function wireShift(id, d_refresh) {
  $view.querySelectorAll('[data-respond]').forEach((b) => b.addEventListener('click', async () => {
    b.disabled = true;
    try {
      const detail = await api(`/shifts/my_shift_detail?shift_id=${encodeURIComponent(id)}`);
      await api(`/shifts/${detail.staff_assignment_id}/respond`, { method: 'PATCH', body: JSON.stringify({ response: b.dataset.respond }) });
      toast(b.dataset.respond === 'accepted' ? 'Shift accepted' : 'Shift declined');
      d_refresh();
    } catch (e) { toast(e.message, true); b.disabled = false; }
  }));
  $view.querySelectorAll('[data-clock]').forEach((b) => b.addEventListener('click', async () => {
    const dir = b.dataset.clock;
    b.disabled = true; const label = b.textContent; b.textContent = 'Getting location…';
    try {
      const detail = await api(`/shifts/my_shift_detail?shift_id=${encodeURIComponent(id)}`);
      const face = document.getElementById('s-face')?.files?.[0];
      if (dir === 'in' && detail.face_validation && !face) throw new Error('Please take a selfie before clocking in.');
      const pos = await getPosition();
      const { latitude, longitude } = pos.coords;
      if (dir === 'in') {
        const fd = new FormData();
        fd.append('assign_id', detail.staff_assignment_id);
        fd.append('guard_lat', latitude); fd.append('guard_lon', longitude);
        if (face) fd.append('face', face);
        await api('/shifts/clock-in', { method: 'POST', body: fd });
        toast('Clocked in');
      } else {
        await api('/shifts/clock-out', { method: 'POST', body: JSON.stringify({ assign_id: detail.staff_assignment_id, user_id: session.user_id, guard_lat: latitude, guard_lon: longitude }) });
        toast('Clocked out');
      }
      d_refresh();
    } catch (e) { toast(e.message, true); b.disabled = false; b.textContent = label; }
  }));
}

let attMonth = ukDate().slice(0, 7);
async function pageAttendance() {
  const [y, m] = attMonth.split('-').map(Number);
  const last = new Date(Date.UTC(y, m, 0)).getUTCDate();
  const [stats, rows] = await Promise.all([
    api(`/attendance/staff/${session.user_id}?year=${y}&month=${m}`).catch(() => null),
    api(`/shifts/my_shifts_range?start=${attMonth}-01&end=${attMonth}-${String(last).padStart(2, '0')}`),
  ]);
  const tiles = rows.filter((r) => r.status !== 'cancelled').map((r) => {
    const ci = parseDt(r.clock_in_time), co = parseDt(r.clock_out_time), st = parseDt(r.start);
    return `<a class="record-tile" href="#shift/${r.id}" style="text-decoration:none;color:inherit">
      <div class="record-tile-head">
        <div class="record-tile-identity">
          <div class="record-tile-title">${esc(r.place_name)}</div>
          <div class="record-tile-sub">${fmtDay(st)}</div>
        </div>
        ${pill(r.attendance_status || (st < new Date() ? 'missed' : r.status))}
      </div>
      <div class="record-tile-meta">
        <div class="record-tile-row"><span class="record-tile-label">Clock in</span><span class="record-tile-val">${fmtTime(ci)}</span></div>
        <div class="record-tile-row"><span class="record-tile-label">Clock out</span><span class="record-tile-val">${fmtTime(co)}</span></div>
        <div class="record-tile-row"><span class="record-tile-label">Hours</span><span class="record-tile-val">${hours(ci, co)}</span></div>
      </div>
    </a>`;
  }).join('');
  const hist = tiles
    ? `<div class="tile-grid">${tiles}</div>`
    : '<div class="card"><div class="tile-empty" style="padding:20px">No shifts this month</div></div>';
  const pct = (v) => (v == null ? '—' : Math.round(Number(v)) + '%');
  const statHtml = stats ? `<div class="s-stats">
    <div class="s-stat"><b>${pct(stats.attendance_rate)}</b><small>Attendance rate</small></div>
    <div class="s-stat"><b>${esc(stats.total_attended)} / ${esc(stats.total_scheduled)}</b><small>Shifts attended</small></div>
    <div class="s-stat"><b>${esc(stats.late_count)}</b><small>Late</small></div>
    <div class="s-stat"><b>${esc(stats.absence_count)}</b><small>Absences</small></div></div>` : '';
  const opts = Array.from({ length: 12 }, (_, i) => { const d = new Date(); d.setUTCDate(1); d.setUTCMonth(d.getUTCMonth() - i); const v = d.toISOString().slice(0, 7); return `<option value="${v}" ${v === attMonth ? 'selected' : ''}>${d.toLocaleDateString('en-GB', { timeZone: 'UTC', month: 'long', year: 'numeric' })}</option>`; }).join('');
  return `<div class="s-wrap">
    <div class="s-page-head"><h2>Attendance</h2><select id="s-month" style="width:auto;min-width:170px">${opts}</select></div>
    ${statHtml}${hist}
  </div>`;
}

async function pageNotifications() {
  const data = await api('/notifications/my_notifications?page=1&limit=50');
  setBadge(data.unread_count);
  const items = (data.notifications || []).map((n) => `<div class="card ${n.is_read ? '' : 's-unread'}" data-nid="${n.id}" data-read="${n.is_read}" style="padding:14px 18px;margin-bottom:10px;cursor:pointer">
    <div class="record-tile-title">${esc(n.title)}</div>
    <div style="margin:4px 0;font-size:13.5px;color:var(--text-2)">${esc(n.body)}</div>
    <div style="font-size:12px;color:var(--text-3)">${esc(n.created_at_human)}</div>
  </div>`).join('') || '<div class="card"><div class="tile-empty" style="padding:24px">No notifications</div></div>';
  return `<div class="s-wrap">
    <div class="s-page-head">
      <h2>Notifications</h2>
      ${data.unread_count ? '<button class="btn btn-sm" id="s-readall">Mark all read</button>' : ''}
    </div>
    ${items}
  </div>`;
}

async function pageCompleteProfile() {
  return `<div class="s-wrap">${renderProfileForm(await api(`/users/fetch_user/${session.user_id}`))}</div>`;
}

async function pageProfile() {
  const r = await api(`/users/fetch_user/${session.user_id}`);
  const u = r.user || {}, d = r.decrypted || {};
  const kv = (k, v) => `<div class="s-kv"><span>${k}</span><span>${esc(v || '—')}</span></div>`;
  return `<div class="s-wrap">
    <div class="s-page-head"><h2>Profile</h2>${pill(u.profile_status)}</div>
    <div class="card">
      <div class="card-header"><div><div class="card-title">${esc(d.full_name || 'Staff Member')}</div><div class="card-sub">${esc(u.staff_id || '')}</div></div></div>
      ${kv('Email', u.email)}${kv('Phone', d.phone)}${kv('Address', d.address)}${kv('Licence', u.license_type)}
      ${kv('Emergency contact', [d.emergency_cntact_name, d.emergency_cntact_num].filter(Boolean).join(' · '))}
      ${EDITABLE_STATUSES.has(u.profile_status)
        ? `<div style="margin-top:16px"><a class="btn btn-primary" style="width:100%" href="#complete-profile">${u.profile_status === 'incomplete' ? 'Fix rejected items' : 'Complete your profile'}</a></div>`
        : '<div class="s-note" style="margin-top:14px;margin-bottom:0">To change personal details or documents, please contact your administrator.</div>'}
    </div>
    <div class="card">
      <div class="card-header"><div class="card-title">Change password</div></div>
      <form id="s-pw">
        <div class="form-row">
          <div class="form-group"><label for="s-pw1">New password</label><input type="password" id="s-pw1" autocomplete="new-password" minlength="6" required></div>
          <div class="form-group"><label for="s-pw2">Confirm new password</label><input type="password" id="s-pw2" autocomplete="new-password" minlength="6" required></div>
        </div>
        <button class="btn btn-primary" type="submit">Update password</button>
      </form>
    </div>
    <button class="btn btn-danger" id="s-logout" type="button" style="width:100%;padding:11px">Sign out</button>
  </div>`;
}

/* ── router ──────────────────────────────────────────────────── */
function setBadge(n) {
  const b = document.getElementById('s-badge');
  if (!b) return;
  b.textContent = n > 99 ? '99+' : String(n || '');
  b.style.display = n > 0 ? 'inline-block' : 'none';
}
async function refreshBadge() {
  try { const d = await api('/notifications/my_notifications?page=1&limit=1'); setBadge(d.unread_count); } catch { /* ignore */ }
}

const TITLES = { home: 'Home', schedule: 'Schedule', attendance: 'Attendance', profile: 'Profile', notifications: 'Notifications', shift: 'Shift', 'complete-profile': 'Your profile' };
let renderToken = 0;

async function render() {
  const [route = 'home', arg] = (location.hash.slice(1) || 'home').split('/');
  const name = TITLES[route] ? route : 'home';
  const token = ++renderToken;
  document.getElementById('s-title').textContent = TITLES[name];
  document.querySelectorAll('#s-tabs .nav-item').forEach((a) => a.classList.toggle('active', a.dataset.tab === (name === 'shift' ? 'schedule' : name === 'complete-profile' ? 'profile' : name)));
  $view.innerHTML = '<div class="s-load">Loading…</div>';
  try {
    const html = await ({ home: pageHome, schedule: pageSchedule, attendance: pageAttendance, notifications: pageNotifications, profile: pageProfile, 'complete-profile': pageCompleteProfile, shift: () => pageShift(arg) }[name])();
    if (token !== renderToken) return;
    $view.innerHTML = html;
    wire(name, arg);
  } catch (e) {
    if (token !== renderToken) return;
    $view.innerHTML = `<div class="s-wrap"><div class="card"><div class="tile-error">${esc(e.message)}</div><div style="text-align:center"><button class="btn" id="s-retry">Retry</button></div></div></div>`;
    document.getElementById('s-retry').addEventListener('click', render);
  }
}

function wire(name, arg) {
  if (name === 'schedule') {
    $view.querySelectorAll('[data-week]').forEach((b) => b.addEventListener('click', () => { weekStart = addDays(weekStart, 7 * Number(b.dataset.week)); render(); }));
  } else if (name === 'attendance') {
    document.getElementById('s-month').addEventListener('change', (e) => { attMonth = e.target.value; render(); });
  } else if (name === 'shift') {
    wireShift(arg, render);
  } else if (name === 'notifications') {
    $view.querySelectorAll('[data-nid][data-read="false"]').forEach((el) => el.addEventListener('click', async () => {
      try { await api(`/notifications/${el.dataset.nid}/read`, { method: 'PATCH' }); el.classList.remove('s-unread'); el.dataset.read = 'true'; refreshBadge(); } catch (e) { toast(e.message, true); }
    }));
    document.getElementById('s-readall')?.addEventListener('click', async () => {
      try { await api('/notifications/notifications/read-all', { method: 'PATCH' }); render(); } catch (e) { toast(e.message, true); }
    });
  } else if (name === 'complete-profile') {
    wireProfileForm($view, {
      submit: (fd) => api(`/users/update/${session.user_id}`, { method: 'PUT', body: fd }),
      onDone: () => { location.hash = '#profile'; },
      toast,
    });
  } else if (name === 'profile') {
    document.getElementById('s-logout').addEventListener('click', signOut);
    document.getElementById('s-pw').addEventListener('submit', async (e) => {
      e.preventDefault();
      const p1 = document.getElementById('s-pw1').value, p2 = document.getElementById('s-pw2').value;
      if (p1 !== p2) return toast('Passwords do not match', true);
      try {
        await api(`/users/change-password/${session.user_id}`, { method: 'PUT', body: JSON.stringify({ password: p1 }) });
        e.target.reset(); toast('Password updated');
      } catch (err) { toast(err.message, true); }
    });
  }
}

function signOut() { logout(); location.replace('../'); }

/* ── boot ────────────────────────────────────────────────────── */
if (!getAccessToken() || !session) {
  location.replace('../');
} else if (session.role === 'admin') {
  location.replace('../');
} else {
  setForceLogoutHandler(() => location.replace('../'));
  document.getElementById('s-bell').addEventListener('click', () => { location.hash = '#notifications'; });
  document.getElementById('s-top-logout')?.addEventListener('click', signOut);
  window.addEventListener('hashchange', render);
  render();
  refreshBadge();
  setInterval(refreshBadge, 60000);
}
