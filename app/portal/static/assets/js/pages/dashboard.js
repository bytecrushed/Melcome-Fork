import { fetchAllAssignedPending } from '../api/shifts-api.js';
import { pill, parseUKDate }       from '../utils.js';

function fmtDateTime(isoStr) {
  if (!isoStr) return '—';
  const d = parseUKDate(isoStr);
  return d ? d.toLocaleString('en-US', {
    weekday: 'short', day: '2-digit', month: 'short',
    hour: '2-digit', minute: '2-digit', hour12: true
  }) : '—';
}

function escHtml(str) {
  return String(str ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

export async function renderDashboard() {
  const listEl  = document.getElementById('dashboard-pending-list');
  const countEl = document.getElementById('dashboard-pending-count');
  if (!listEl) return;

  listEl.innerHTML = `
    <div style="padding:32px;text-align:center;color:var(--text-3);font-size:14px">Loading…</div>`;

  try {
    const items = await fetchAllAssignedPending();

    if (countEl) countEl.textContent = items.length || '0';

    if (!items.length) {
      listEl.innerHTML = `
        <div style="padding:48px 24px;text-align:center">
          <svg width="34" height="34" viewBox="0 0 24 24" fill="none" stroke="#b0bdb2" stroke-width="1.4"
               stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto 12px">
            <rect x="2" y="3" width="20" height="14" rx="2"/><path d="M8 21h8M12 17v4"/>
          </svg>
          <div style="color:var(--text-3);font-size:15px">No pending assignments</div>
        </div>`;
      return;
    }

    listEl.innerHTML = items.slice(0, 30).map(a => {
      const name  = a.full_name  ?? a.staff_name ?? a.user?.full_name ?? '—';
      const place = a.place_name ?? a.shift?.place_name ?? '—';
      const start = a.start      ?? a.shift?.start      ?? a.shift_start ?? null;
      const status = a.status    ?? a.shift_assignment_status ?? 'pending';
      const ini = name.trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase() || '?';
      return `
        <div style="display:flex;align-items:center;gap:12px;padding:12px 20px;
                    border-bottom:1px solid var(--border);transition:background .12s"
             onmouseover="this.style.background='var(--g3)'" onmouseout="this.style.background=''">
          <div style="width:36px;height:36px;border-radius:50%;background:var(--g3);
                      display:flex;align-items:center;justify-content:center;
                      font-size:12px;font-weight:700;color:var(--g);flex-shrink:0">${ini}</div>
          <div style="flex:1;min-width:0">
            <div style="font-size:14px;font-weight:500;color:var(--text);
                        white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${escHtml(name)}</div>
            <div style="font-size:12px;color:var(--text-3);margin-top:2px">
              ${escHtml(place)}${start ? ' &nbsp;·&nbsp; ' + fmtDateTime(start) : ''}
            </div>
          </div>
          <div style="flex-shrink:0">${pill(status)}</div>
        </div>`;
    }).join('');
  } catch (e) {
    listEl.innerHTML = `
      <div style="padding:24px;text-align:center;color:var(--red);font-size:14px">
        Failed to load — ${escHtml(e.message)}
      </div>`;
    if (countEl) countEl.textContent = '—';
  }
}
