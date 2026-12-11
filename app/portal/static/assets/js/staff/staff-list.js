import { fetchStaffPage, fetchPendingStaff,
         fetchInvitedStaff, fetchStaffByStatus,
         fetchUsersByName, fetchUserById }    from '../api/staff-api.js';
/* global XLSX — loaded via CDN in index.html */
import { setBucket, getBucket,
         getBucketMeta, hasBucket }          from '../store/staff-store.js';
import { buildPagination }                   from '../utils.js';
import { openStaffDetail,
         normaliseFullProfile }              from './staff-detail.js';

export const STAFF_TABS = [
  { key: 'active',    label: 'Active',    color: '#038992' },
  { key: 'pending',   label: 'Pending',   color: '#b45309' },
  { key: 'invited',   label: 'Invited',   color: '#185FA5' },
  { key: 'rejected',  label: 'Rejected',  color: '#b91c1c' },
  { key: 'suspended', label: 'Suspended', color: '#d97706' },
  { key: 'closed',    label: 'Closed',    color: '#555'    }
];

export const STAFF_PAGE_SIZE = 10;
let currentStaffTab  = 'active';
let currentStaffPage = 1;
let staffSearchQ     = '';
let searchPage       = 1;
let _searchTimer     = null;
let _allPage         = 1;
let _allTotal        = 0;
let _allPageSize     = 10;
let _allStaffData    = null;   /* cached full profiles for All Records tab + export */

/* ── Tab count ───────────────────────────────────────────────── */
function tabCount(key) {
  return getBucketMeta(key).total || getBucket(key).length;
}

/* ── Tab bar ─────────────────────────────────────────────────── */
export function renderStaffTabs() {
  const bar = document.getElementById('staff-tab-bar');
  if (!bar) return;

  const allTabEntry = { key: 'all', label: 'All Records', color: '#038992' };
  const tabs = [...STAFF_TABS, allTabEntry];

  bar.innerHTML = tabs.map(t => {
    const count    = t.key === 'all' ? (_allTotal || '') : (tabCount(t.key) || '');
    const isActive = t.key === currentStaffTab;
    return `<button class="staff-tab${isActive ? ' active' : ''}"
               data-tab="${t.key}"
               style="${isActive ? `border-bottom-color:${t.color};color:${t.color}` : ''}">
      ${t.label}
      <span class="tab-count" style="${isActive ? `background:${t.color}` : ''}">
        ${count}
      </span>
    </button>`;
  }).join('');

  bar.querySelectorAll('.staff-tab').forEach(btn => {
    btn.addEventListener('click', () => {
      const prev       = currentStaffTab;
      currentStaffTab  = btn.dataset.tab;
      currentStaffPage = 1;
      _allPage         = 1;
      staffSearchQ     = '';
      void prev; /* cache is kept across tab switches; use Refresh button to reload */
      const inp = document.getElementById('staff-tab-search');
      if (inp) inp.value = '';
      renderStaffList();
    });
  });
}

/* ── Fetch data for the active tab ───────────────────────────── */
function extractItems(d) {
  if (Array.isArray(d))          return d;
  if (Array.isArray(d?.items))   return d.items;
  if (Array.isArray(d?.results)) return d.results;
  if (Array.isArray(d?.data))    return d.data;
  return [];
}

async function fetchTabData() {
  /* active tab always re-fetches on page change; others use prefetch cache */
  switch (currentStaffTab) {
    case 'active': {
      const data  = await fetchStaffPage(currentStaffPage);
      const items = extractItems(data);
      setBucket('active', items, {
        total:     data.total     ?? data.count ?? items.length,
        page:      data.page      ?? currentStaffPage,
        page_size: data.page_size ?? items.length,
        has_next:  data.has_next  ?? false
      });
      break;
    }
    case 'pending':
      if (!hasBucket('pending')) {
        const data = await fetchPendingStaff();
        setBucket('pending', extractItems(data));
      }
      break;
    case 'invited':
      if (!hasBucket('invited')) {
        const data = await fetchInvitedStaff();
        setBucket('invited', extractItems(data));
      }
      break;
    case 'suspended':
    case 'rejected':
    case 'closed':
      if (!hasBucket(currentStaffTab)) {
        const data = await fetchStaffByStatus(currentStaffTab);
        setBucket(currentStaffTab, extractItems(data));
      }
      break;
    default:
      if (!hasBucket(currentStaffTab)) setBucket(currentStaffTab, []);
  }
}

/* ── Search results render ───────────────────────────────────── */
async function renderSearchResults() {
  const grid = document.getElementById('staff-card-grid');
  if (!grid) return;
  grid.style.display = '';

  grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">Searching…</div>`;

  let data;
  try {
    data = await fetchUsersByName(staffSearchQ, searchPage);
  } catch (e) {
    grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--red);font-size:14px">Search failed — ${e.message}</div>`;
    return;
  }

  const items = data.items || [];
  const total = data.total || 0;
  const start = (searchPage - 1) * STAFF_PAGE_SIZE + 1;

  /* search results banner */
  const bannerEl = document.getElementById('staff-search-banner');
  if (bannerEl) {
    bannerEl.style.display = 'flex';
    bannerEl.querySelector('.search-banner-text').textContent =
      `${total} result${total !== 1 ? 's' : ''} for "${staffSearchQ}"`;
  }

  if (items.length === 0) {
    grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">No staff found for "${staffSearchQ}"</div>`;
  } else {
    grid.innerHTML = items.map(s => staffCardHTML(s)).join('');
    grid.querySelectorAll('.staff-card[data-id]').forEach(card => {
      card.addEventListener('click', () => openStaffDetail(parseInt(card.dataset.id)));
    });
  }

  const infoEl = document.getElementById('staff-list-info');
  if (infoEl) infoEl.textContent = total
    ? `Showing ${Math.min(start, total)}–${Math.min(start + STAFF_PAGE_SIZE - 1, total)} of ${total}`
    : '';

  buildPagination('staff-list-pg', null, searchPage, total, STAFF_PAGE_SIZE,
    p => { searchPage = p; renderSearchResults(); });
}

/* ── Clear search ────────────────────────────────────────────── */
export function clearSearch() {
  staffSearchQ = '';
  searchPage   = 1;
  const inp = document.getElementById('staff-tab-search');
  if (inp) inp.value = '';
  const bannerEl = document.getElementById('staff-search-banner');
  if (bannerEl) bannerEl.style.display = 'none';
  renderStaffList();
}

/* ── Main render ─────────────────────────────────────────────── */
export async function renderStaffList() {
  /* if a search is active, delegate to search renderer */
  if (staffSearchQ.trim().length >= 2) {
    return renderSearchResults();
  }

  /* All Records tab has its own dedicated renderer */
  if (currentStaffTab === 'all') {
    return renderAllStaffTable();
  }

  /* Hide export button for regular status tabs */
  const exportBtn = document.getElementById('staff-export-btn');
  if (exportBtn) exportBtn.style.display = 'none';

  const grid = document.getElementById('staff-card-grid');
  if (!grid) return;
  grid.style.display = '';

  /* hide search banner when showing tab data */
  const bannerEl = document.getElementById('staff-search-banner');
  if (bannerEl) bannerEl.style.display = 'none';

  grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">Loading...</div>`;

  try {
    await fetchTabData();
  } catch (e) {
    console.error('[staff] fetchTabData error:', e);
    const g = document.getElementById('staff-card-grid');
    const infoEl = document.getElementById('staff-list-info');
    if (infoEl) infoEl.textContent = '';
    if (g) g.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--red);font-size:14px">
      Failed to load — ${e.message}</div>`;
    return;
  }

  /* Re-query in case the element was replaced while the fetch was in flight */
  const liveGrid = document.getElementById('staff-card-grid');
  if (!liveGrid) {
    console.warn('[staff] renderStaffList: liveGrid gone after fetch (navigated away?)');
    return;
  }

  renderStaffTabs();

  const items = getBucket(currentStaffTab);
  const meta  = getBucketMeta(currentStaffTab);
  const total = meta.total || items.length;
  const start = (currentStaffPage - 1) * STAFF_PAGE_SIZE + 1;

  const slice = meta.page_size
    ? items
    : items.slice((currentStaffPage - 1) * STAFF_PAGE_SIZE, currentStaffPage * STAFF_PAGE_SIZE);

  try {
    if (slice.length === 0) {
      liveGrid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">No staff found</div>`;
    } else {
      liveGrid.innerHTML = slice.map(s => staffCardHTML(s)).join('');
      liveGrid.querySelectorAll('.staff-card[data-id]').forEach(card => {
        card.addEventListener('click', () => openStaffDetail(parseInt(card.dataset.id)));
      });
    }
  } catch (e) {
    console.error('[staff] render error:', e);
    liveGrid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--red);font-size:14px">Render error — ${e.message}</div>`;
  }

  const infoEl = document.getElementById('staff-list-info');
  if (infoEl) infoEl.textContent = total
    ? `Showing ${Math.min(start, total)}–${Math.min(start + STAFF_PAGE_SIZE - 1, total)} of ${total}`
    : '';

  buildPagination('staff-list-pg', null, currentStaffPage, total, STAFF_PAGE_SIZE,
    p => { currentStaffPage = p; renderStaffList(); });
}

/* ── Invited-only card (envelope + email) ────────────────────── */
function invitedCardHTML(s) {
  const email = s.email || 'No email';
  return `<div class="staff-card" style="display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;padding:28px 20px;text-align:center">
    <div style="width:64px;height:64px;border-radius:50%;background:var(--g3);display:flex;align-items:center;justify-content:center">
      <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="#038992" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">
        <rect x="2" y="4" width="20" height="16" rx="2"/>
        <path d="M2 7l10 7 10-7"/>
      </svg>
    </div>
    <div>
      <div style="font-size:14px;font-weight:500;color:var(--text);word-break:break-all">${email}</div>
      <div style="font-size:12px;color:var(--text-3);margin-top:4px">Invite sent · awaiting signup</div>
    </div>
    <span class="pill pill-blue">Invited</span>
  </div>`;
}

/* ── Card HTML ───────────────────────────────────────────────── */
function staffCardHTML(s) {
  if (s.profile_status === 'invited') return invitedCardHTML(s);
  const statusCfg = {
    active:    { pill: 'pill-green', label: 'Active'    },
    pending:   { pill: 'pill-amber', label: 'Pending'   },
    invited:   { pill: 'pill-blue',  label: 'Invited'   },
    rejected:  { pill: 'pill-red',   label: 'Rejected'  },
    suspended: { pill: 'pill-amber', label: 'Suspended' },
    closed:    { pill: 'pill-gray',  label: 'Closed'    }
  };
  const cfg  = statusCfg[s.profile_status] || statusCfg.active;
  const name = s.full_name || 'Pending registration';
  const sub  = s.license_type || s.role || '';

  const avatarEl = s.photo
    ? `<img src="${s.photo}" alt="${name}"
            style="width:64px;height:64px;border-radius:50%;object-fit:cover;border:2.5px solid #c8e6cf;display:block;margin:0 auto 10px"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">`
    : '';
  const initEl = `<div style="width:64px;height:64px;border-radius:50%;background:${s.color || '#888'};
                  color:#fff;display:${s.photo ? 'none' : 'flex'};align-items:center;
                  justify-content:center;font-size:22px;font-weight:700;
                  border:2.5px solid rgba(255,255,255,.4);margin:0 auto 10px">${s.initials}</div>`;

  const badgeWarning = s.badge_exp && new Date(s.badge_exp) < new Date(Date.now() + 90 * 86400000)
    ? `<div style="font-size:11px;color:#b45309;margin-top:4px">⚠ Badge exp: ${s.badge_exp}</div>` : '';

  const metaLine = s.profile_status === 'pending'
    ? `<div style="font-size:12px;color:#b45309;margin-top:3px">Awaiting verification</div>`
    : s.profile_status === 'invited'
    ? `<div style="font-size:12px;color:var(--text-3);margin-top:3px">Invite sent · awaiting signup</div>`
    : s.profile_status === 'rejected'
    ? `<div style="font-size:12px;color:#b91c1c;margin-top:3px">${(s.rejection_reasons || []).join(', ')}</div>`
    : s.profile_status === 'suspended'
    ? `<div style="font-size:12px;color:#b45309;margin-top:3px">${s.suspension_reason || 'Suspended'}</div>`
    : `<div style="font-size:12px;color:var(--text-3);margin-top:3px">ID: ${s.staff_id || '—'}</div>`;

  return `<div class="staff-card" data-id="${s.id}" title="Click to view profile">
    <div style="text-align:center">
      ${avatarEl}${initEl}
      <div style="font-size:15px;font-weight:500;color:var(--text)">${name}</div>
      <div style="font-size:12px;color:var(--text-3);margin-top:2px">${sub}</div>
      ${metaLine}
      ${badgeWarning}
    </div>
    <div style="margin-top:12px;display:flex;justify-content:center">
      <span class="pill ${cfg.pill}">${cfg.label}</span>
    </div>
  </div>`;
}

/* ── Load all staff with full profiles (shared by table + export) ─ */
async function loadAllProfileData(onProgress) {
  /* Step 1: collect all IDs by paginating the list endpoint */
  const basicList = [];
  let page = 1, hasNext = true;
  while (hasNext) {
    const d     = await fetchStaffPage(page++);
    const items = extractItems(d);
    basicList.push(...items);
    hasNext = !!d.has_next;
    _allTotal  = d.total || basicList.length;
  }
  renderStaffTabs();

  /* Step 2: fetch full profiles in batches of 10 concurrent */
  const profiles = new Array(basicList.length);
  const BATCH    = 10;
  let   loaded   = 0;

  for (let i = 0; i < basicList.length; i += BATCH) {
    const chunk   = basicList.slice(i, i + BATCH);
    const results = await Promise.allSettled(
      chunk.map(s => fetchUserById(s.id).then(raw => normaliseFullProfile(raw)))
    );
    results.forEach((r, j) => {
      const base = basicList[i + j];
      profiles[i + j] = r.status === 'fulfilled'
        ? { ...r.value, email: r.value.email || base.email }
        : { id: base.id, staff_id: base.staff_id, full_name: base.full_name,
            email: base.email, license_type: base.license_type };
      loaded++;
    });
    if (onProgress) onProgress(loaded, basicList.length);
  }

  _allStaffData = profiles;
  return profiles;
}

/* ── Render the All Records table from a profiles array ──────── */
function renderAllStaffTableFromData(profiles, grid, infoEl) {
  if (infoEl) infoEl.textContent = `${profiles.length} staff records`;

  if (!profiles.length) {
    grid.innerHTML = `<div style="text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">No staff records found</div>`;
    return;
  }

  const esc = s => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  const cel = (v, minW = 130, mono = false) =>
    `<td style="font-size:13px;color:var(--text-2);white-space:nowrap;min-width:${minW}px${mono ? ';font-family:monospace' : ''};padding:10px 14px">${esc(v) || '<span style="color:var(--text-3)">—</span>'}</td>`;

  /* Sort alphabetically by full_name */
  const sorted = [...profiles].sort((a, b) =>
    (a.full_name || '').trim().localeCompare((b.full_name || '').trim()));

  /* Find which letters are present */
  const usedLetters = new Set(sorted.map(s => (s.full_name || '').trim()[0]?.toUpperCase()).filter(Boolean));

  /* Mark the first row of each letter group */
  const letterFirstIdx = {};
  sorted.forEach((s, i) => {
    const l = (s.full_name || '').trim()[0]?.toUpperCase();
    if (l && !(l in letterFirstIdx)) letterFirstIdx[l] = i;
  });

  const ALPHA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');

  /* Column definitions: [header, minWidth, monoFont] */
  const COLS = [
    ['Full Name',               200, false],
    ['Preferred Name',          150, false],
    ['Date of Birth',           130, false],
    ['Address',                 200, false],
    ['Phone',                   130, true ],
    ['NI',                      130, true ],
    ['Share Code',              120, false],
    ['Licence Type',            120, false],
    ['Emergency Contact',       170, false],
    ['Emergency Number',        150, true ],
    ['Emergency Relationship',  160, false],
  ];

  const tbody = sorted.map((s, i) => {
    const initials = (s.full_name || '?').trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase();
    const licTag   = s.license_type
      ? `<span class="pill pill-green" style="font-size:11px;text-transform:uppercase;white-space:nowrap">${esc(s.license_type)}</span>`
      : '<span style="color:var(--text-3)">—</span>';
    const letter   = (s.full_name || '').trim()[0]?.toUpperCase();
    const anchorId = (letter && letterFirstIdx[letter] === i) ? `id="ar-letter-${letter}"` : '';
    return `<tr ${anchorId} style="cursor:pointer" onclick="window.openStaffDetail(${s.id})" title="View full profile">
      <td style="white-space:nowrap;min-width:200px;padding:10px 14px">
        <div style="display:flex;align-items:center;gap:8px">
          <div style="width:30px;height:30px;border-radius:50%;background:rgba(3,137,146,.16);color:#038992;
                      display:flex;align-items:center;justify-content:center;
                      font-size:11px;font-weight:700;flex-shrink:0">${initials}</div>
          <div>
            <div style="font-weight:500;font-size:14px">${esc(s.full_name) || '—'}</div>
            <div style="font-size:11px;color:var(--text-3);font-family:monospace">${esc(s.staff_id) || ''}</div>
          </div>
        </div>
      </td>
      ${cel(s.prefered_name,    150)}
      ${cel(s.dob,              130)}
      <td style="font-size:13px;color:var(--text-2);min-width:200px;padding:10px 14px;max-width:260px;white-space:normal;word-break:break-word">${esc(s.address) || '<span style="color:var(--text-3)">—</span>'}</td>
      ${cel(s.phone,            130, true)}
      ${cel(s.ni,               130, true)}
      ${cel(s.share_code,       120)}
      <td style="min-width:120px;padding:10px 14px">${licTag}</td>
      ${cel(s.emergency_cntat_name || s.emergency_cntact_name, 170)}
      ${cel(s.emergency_cntact_num,  150, true)}
      ${cel(s.relationship_wit_cntat, 160)}
    </tr>`;
  }).join('');

  const alphaStrip = ALPHA.map(l => {
    const hasData = usedLetters.has(l);
    return `<button
      id="ar-btn-${l}"
      style="width:100%;height:28px;font-size:12px;font-weight:700;border:none;border-radius:6px;
             padding:0;line-height:1;transition:background .15s,color .15s;
             ${hasData ? 'color:var(--g);background:none;cursor:pointer' : 'color:#d0d8d4;background:none;cursor:default'}"
      ${hasData ? `onclick="window._arJumpLetter('${l}')"
                  onmouseenter="if(this.style.background!='var(--g)')this.style.background='#e2f0eb'"
                  onmouseleave="if(this.style.background!='var(--g)')this.style.background='none'"` : 'disabled'}
    >${l}</button>`;
  }).join('');

  grid.innerHTML = `
    <div style="display:flex;align-items:center;justify-content:flex-end;gap:6px;margin-bottom:10px">
      <span style="font-size:12px;color:var(--text-3);margin-right:4px">Scroll table</span>
      <button class="tab-scroll-arrow" onclick="document.getElementById('ar-table-scroll').scrollBy({left:-320,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>
      </button>
      <button class="tab-scroll-arrow" onclick="document.getElementById('ar-table-scroll').scrollBy({left:320,behavior:'smooth'})">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>
      </button>
    </div>
    <div style="display:flex;align-items:flex-start;gap:0">
      <div id="ar-table-scroll" style="overflow-x:auto;flex:1;min-width:0">
        <table style="border-collapse:collapse;table-layout:auto">
          <thead>
            <tr>
              ${COLS.map(([h, w]) =>
                `<th style="white-space:nowrap;min-width:${w}px;padding:10px 14px;
                            text-align:left;font-size:12px;font-weight:600;
                            text-transform:uppercase;letter-spacing:.4px;
                            border-bottom:2px solid var(--border)">${h}</th>`
              ).join('')}
            </tr>
          </thead>
          <tbody>${tbody}</tbody>
        </table>
      </div>
      <!-- Alphabet jump strip -->
      <div style="flex-shrink:0;width:44px;display:flex;flex-direction:column;align-items:stretch;
                  padding:6px 4px;gap:2px;border-left:1px solid var(--border);background:#f9fcf9;
                  position:sticky;top:0;max-height:80vh;overflow-y:auto;align-self:flex-start">
        ${alphaStrip}
      </div>
    </div>`;

  /* Scroll-to-letter + active highlight handler */
  window._arJumpLetter = function(letter) {
    /* Clear previous active */
    document.querySelectorAll('[id^="ar-btn-"]').forEach(b => {
      if (b.id !== `ar-btn-${letter}`) {
        b.style.background = 'none';
        b.style.color      = 'var(--g)';
      }
    });
    /* Set active */
    const btn = document.getElementById(`ar-btn-${letter}`);
    if (btn) {
      btn.style.background = 'var(--g)';
      btn.style.color      = '#fff';
    }
    const target = document.getElementById(`ar-letter-${letter}`);
    if (target) target.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };
}

/* ── All Records table (no pagination, full details) ─────────── */
async function renderAllStaffTable() {
  const grid = document.getElementById('staff-card-grid');
  if (!grid) return;

  grid.style.display = 'block';
  document.getElementById('staff-export-btn')?.style.setProperty('display', '');
  document.getElementById('staff-search-banner')?.style.setProperty('display', 'none');
  document.getElementById('staff-list-pg')?.replaceChildren();

  const infoEl = document.getElementById('staff-list-info');

  /* Use cached data if available — instant render */
  if (_allStaffData) {
    renderAllStaffTableFromData(_allStaffData, grid, infoEl);
    return;
  }

  /* Progress UI while loading */
  const showProgress = (loaded, total) => {
    const pct = total ? Math.round(loaded / total * 100) : 0;
    grid.innerHTML = `
      <div style="padding:56px 24px;text-align:center">
        <div style="font-size:15px;font-weight:600;color:var(--text);margin-bottom:20px">
          Loading staff profiles…
        </div>
        <div style="width:320px;max-width:100%;margin:0 auto;background:var(--border);
                    border-radius:8px;height:10px;overflow:hidden">
          <div style="height:100%;background:var(--g);border-radius:8px;
                      width:${pct}%;transition:width .15s"></div>
        </div>
        <div style="margin-top:12px;font-size:13px;color:var(--text-3)">
          ${loaded} / ${total} profiles loaded
        </div>
      </div>`;
    if (infoEl) infoEl.textContent = '';
  };

  showProgress(0, 0);

  try {
    const profiles = await loadAllProfileData(showProgress);
    renderAllStaffTableFromData(profiles, grid, infoEl);
  } catch (e) {
    grid.innerHTML = `<div style="text-align:center;padding:40px 0;color:var(--red);font-size:14px">
      Failed to load — ${e.message}</div>`;
  }
}

/* ── Excel export ─────────────────────────────────────────────── */
export async function exportAllStaff() {
  const btn = document.getElementById('staff-export-btn');
  const origHTML = btn?.innerHTML || '';
  if (btn) { btn.disabled = true; btn.textContent = 'Exporting…'; }

  try {
    /* Use cached data if the tab was already loaded, otherwise fetch fresh */
    let profiles = _allStaffData;
    if (!profiles) {
      if (btn) btn.textContent = 'Loading profiles…';
      profiles = await loadAllProfileData(null);
    }

    const rows = profiles.map(s => ({
      'Full Name':                    s.full_name               || '',
      'Preferred Name':               s.prefered_name           || '',
      'Date of Birth':                s.dob                     || '',
      'Address':                      s.address                 || '',
      'Phone':                        s.phone                   || '',
      'NI':                           s.ni                      || '',
      'Share Code':                   s.share_code              || '',
      'Licence Type':                 s.license_type            || '',
      'Emergency Contact Name':       s.emergency_cntat_name || s.emergency_cntact_name || '',
      'Emergency Contact Number':     s.emergency_cntact_num    || '',
      'Emergency Contact Relationship': s.relationship_wit_cntat || '',
    }));

    const wb = window.XLSX.utils.book_new();
    const ws = window.XLSX.utils.json_to_sheet(rows);

    /* auto-size columns */
    const colWidths = Object.keys(rows[0] || {}).map(key => ({
      wch: Math.max(key.length, ...rows.map(r => String(r[key] || '').length), 10)
    }));
    ws['!cols'] = colWidths;

    window.XLSX.utils.book_append_sheet(wb, ws, 'Staff Records');
    const date = new Date().toISOString().slice(0, 10);
    window.XLSX.writeFile(wb, `melcombe-staff-records-${date}.xlsx`);
  } catch (e) {
    window.showToast?.('Export failed', e.message || 'Could not export staff records.', 'error');
  } finally {
    if (btn) { btn.disabled = false; btn.innerHTML = origHTML; }
  }
}

/* ── Prefetch all tabs in parallel so counts show immediately ─── */
async function prefetchAllTabs() {
  const fetches = [
    fetchStaffPage(1).then(d => {
      const items = extractItems(d);
      setBucket('active', items, {
        total: d.total ?? d.count ?? items.length, page: d.page ?? 1,
        page_size: d.page_size ?? items.length, has_next: d.has_next ?? false
      });
    }).catch(() => {}),
    fetchPendingStaff()             .then(d => setBucket('pending',   extractItems(d))).catch(() => {}),
    fetchInvitedStaff()             .then(d => setBucket('invited',   extractItems(d))).catch(() => {}),
    fetchStaffByStatus('suspended') .then(d => setBucket('suspended', extractItems(d))).catch(() => {}),
    fetchStaffByStatus('rejected')  .then(d => setBucket('rejected',  extractItems(d))).catch(() => {}),
    fetchStaffByStatus('closed')    .then(d => setBucket('closed',    extractItems(d))).catch(() => {}),
  ];

  /* update tab counts as each one resolves */
  fetches.forEach(p => p.then(() => renderStaffTabs()));

  await Promise.allSettled(fetches);
}

/* ── Init ────────────────────────────────────────────────────── */
export async function initStaffPage() {
  /* Reset to defaults so stale state from a previous visit doesn't persist */
  currentStaffTab  = 'active';
  currentStaffPage = 1;
  staffSearchQ     = '';

  renderStaffTabs(); // render immediately with empty counts
  renderStaffList(); // starts fetching active tab + rendering cards

  /* fire all other tab fetches in background — counts update as they arrive */
  prefetchAllTabs();

  const inp = document.getElementById('staff-tab-search');
  if (inp) {
    inp.addEventListener('input', () => {
      const q = inp.value.trim();
      clearTimeout(_searchTimer);

      if (q.length === 0) {
        staffSearchQ = '';
        searchPage   = 1;
        const bannerEl = document.getElementById('staff-search-banner');
        if (bannerEl) bannerEl.style.display = 'none';
        renderStaffList();
        return;
      }

      /* debounce 350ms before firing API */
      _searchTimer = setTimeout(() => {
        staffSearchQ = q;
        searchPage   = 1;
        renderSearchResults();
      }, 350);
    });
  }
}
