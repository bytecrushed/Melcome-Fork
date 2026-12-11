import { fetchStaffPage, fetchPendingStaff,
         fetchInvitedStaff, fetchStaffByStatus,
         fetchUsersByName, fetchUserById }    from '../api/staff-api.js';
/* global XLSX — loaded via CDN in index.html */
import { setBucket, getBucket,
         getBucketMeta, hasBucket }          from '../store/staff-store.js';
import { buildPagination }                   from '../utils.js';
import { normaliseLicense }                  from '../normalise.js';
import { animateWorkflowTabSlider }           from '../animations.js';
import { openStaffDetail,
         normaliseFullProfile }              from './staff-detail.js';

export const STAFF_TABS = [
  { key: 'active',    label: 'Active' },
  { key: 'pending',   label: 'Pending' },
  { key: 'invited',   label: 'Invited' },
  { key: 'rejected',  label: 'Rejected' },
  { key: 'suspended', label: 'Suspended' },
  { key: 'closed',    label: 'Closed' }
];

export const STAFF_PAGE_SIZE = 10;
let currentStaffTab    = 'active';
let currentStaffPage   = 1;
let staffSearchQ       = '';
let staffLicenseFilter = 'all';
let searchPage         = 1;
let _searchTimer       = null;
let _allPage           = 1;
let _allTotal          = 0;
let _allPageSize       = 10;
let _allStaffData      = null;   /* cached full profiles for All Records tab + export */
const _knownLicenses   = new Map(); /* lowerKey -> canonical formatted label */

function escAttr(s) {
  return String(s ?? '').replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function populateLicenseFilter(items = []) {
  for (const s of items) {
    const lic = normaliseLicense(s?.license_type);
    if (lic) _knownLicenses.set(lic.toLowerCase(), lic);
  }
  const sel = document.getElementById('staff-license-filter');
  if (!sel) return;
  const sorted = Array.from(_knownLicenses.values()).sort((a, b) => a.localeCompare(b));
  const cur = staffLicenseFilter;
  sel.innerHTML = [
    '<option value="all">All licence types</option>',
    ...sorted.map(l => `<option value="${escAttr(l.toLowerCase())}">${escAttr(l)}</option>`),
    '<option value="none">No licence</option>',
  ].join('');
  const validValues = new Set(['all', 'none', ...sorted.map(l => l.toLowerCase())]);
  sel.value = validValues.has(cur) ? cur : 'all';
  staffLicenseFilter = sel.value;
}

function matchesLicenseFilter(s) {
  if (staffLicenseFilter === 'all') return true;
  const lic = normaliseLicense(s?.license_type);
  if (staffLicenseFilter === 'none') return !lic;
  return !!lic && lic.toLowerCase() === staffLicenseFilter;
}

/* ── Tab count ───────────────────────────────────────────────── */
function tabCount(key) {
  return getBucketMeta(key).total || getBucket(key).length;
}

/* ── Tab bar ─────────────────────────────────────────────────── */
export function renderStaffTabs() {
  const bar = document.getElementById('staff-tab-bar');
  if (!bar) return;

  const allTabEntry = { key: 'all', label: 'All Records' };
  const tabs = [...STAFF_TABS, allTabEntry];

  bar.innerHTML = tabs.map(t => {
    const count    = t.key === 'all' ? (_allTotal || '') : (tabCount(t.key) || '');
    const isActive = t.key === currentStaffTab;
    return `<button class="staff-tab ops-workflow-tab${isActive ? ' active' : ''}"
               data-tab="${t.key}">
      ${t.label}
      <span class="tab-count">
        ${count}
      </span>
    </button>`;
  }).join('');
  animateWorkflowTabSlider(bar);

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
  grid.className = 'tile-grid';
  grid.style.display = '';

  grid.innerHTML = `<div class="tile-empty">Searching…</div>`;

  let data;
  try {
    data = await fetchUsersByName(staffSearchQ, searchPage);
  } catch (e) {
    grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--red);font-size:14px">Search failed — ${e.message}</div>`;
    return;
  }

  const rawItems = data.items || [];
  populateLicenseFilter(rawItems);
  const items = rawItems.filter(matchesLicenseFilter);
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
    const emptyMsg = staffLicenseFilter !== 'all' && rawItems.length > 0
      ? `No staff on this page match the selected licence filter for "${staffSearchQ}"`
      : `No staff found for "${staffSearchQ}"`;
    grid.innerHTML = `<div class="tile-empty">${emptyMsg}</div>`;
  } else {
    grid.className = 'tile-grid';
    grid.innerHTML = items.map(s => staffCardHTML(s)).join('');
    grid.querySelectorAll('.record-tile[data-id]').forEach(card => {
      card.addEventListener('click', () => openStaffDetail(parseInt(card.dataset.id)));
    });
  }

  const infoEl = document.getElementById('staff-list-info');
  if (infoEl) {
    if (staffLicenseFilter !== 'all') {
      infoEl.textContent = `Showing ${items.length} matching on page ${searchPage} (${total} total)`;
    } else {
      infoEl.textContent = total
        ? `Showing ${Math.min(start, total)}–${Math.min(start + STAFF_PAGE_SIZE - 1, total)} of ${total}`
        : '';
    }
  }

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
  grid.className = 'tile-grid';
  grid.style.display = '';

  /* hide search banner when showing tab data */
  const bannerEl = document.getElementById('staff-search-banner');
  if (bannerEl) bannerEl.style.display = 'none';

  grid.innerHTML = `<div class="tile-empty">Loading...</div>`;

  try {
    await fetchTabData();
  } catch (e) {
    console.error('[staff] fetchTabData error:', e);
    const g = document.getElementById('staff-card-grid');
    const infoEl = document.getElementById('staff-list-info');
    if (infoEl) infoEl.textContent = '';
    if (g) g.innerHTML = `<div class="tile-error">Failed to load — ${e.message}</div>`;
    return;
  }

  /* Re-query in case the element was replaced while the fetch was in flight */
  const liveGrid = document.getElementById('staff-card-grid');
  if (!liveGrid) {
    console.warn('[staff] renderStaffList: liveGrid gone after fetch (navigated away?)');
    return;
  }
  liveGrid.className = 'tile-grid';

  renderStaffTabs();

  const items = getBucket(currentStaffTab);
  populateLicenseFilter(items);
  const meta  = getBucketMeta(currentStaffTab);
  const isServerPaged = !!meta.page_size;
  const filtered = items.filter(matchesLicenseFilter);
  const total = isServerPaged ? (meta.total || items.length) : filtered.length;
  const start = (currentStaffPage - 1) * STAFF_PAGE_SIZE + 1;

  const slice = isServerPaged
    ? filtered
    : filtered.slice((currentStaffPage - 1) * STAFF_PAGE_SIZE, currentStaffPage * STAFF_PAGE_SIZE);

  try {
    if (slice.length === 0) {
      liveGrid.innerHTML = `<div class="tile-empty">No staff found</div>`;
    } else {
      liveGrid.innerHTML = slice.map(s => staffCardHTML(s)).join('');
      liveGrid.querySelectorAll('.record-tile[data-id]').forEach(card => {
        card.addEventListener('click', () => openStaffDetail(parseInt(card.dataset.id)));
      });
    }
  } catch (e) {
    console.error('[staff] render error:', e);
    liveGrid.innerHTML = `<div class="tile-error">Render error — ${e.message}</div>`;
  }

  const infoEl = document.getElementById('staff-list-info');
  if (infoEl) {
    if (isServerPaged && staffLicenseFilter !== 'all') {
      infoEl.textContent = `Showing ${slice.length} matching on page ${currentStaffPage} (${total} total)`;
    } else {
      infoEl.textContent = total
        ? `Showing ${Math.min(start, total)}–${Math.min(start + STAFF_PAGE_SIZE - 1, total)} of ${total}`
        : '';
    }
  }

  buildPagination('staff-list-pg', null, currentStaffPage, total, STAFF_PAGE_SIZE,
    p => { currentStaffPage = p; renderStaffList(); });
}

/* ── Invited-only tile ───────────────────────────────────────── */
function invitedCardHTML(s) {
  const email = escAttr(s.email || 'No email');
  return `<div class="record-tile record-tile--static">
    <div class="record-tile-head">
      <div class="record-tile-identity">
        <div class="avatar-init">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
            <rect x="2" y="4" width="20" height="16" rx="2"/>
            <path d="M2 7l10 7 10-7"/>
          </svg>
        </div>
        <div style="min-width:0">
          <div class="record-tile-title" title="${email}">${email}</div>
          <div class="record-tile-sub">Invite sent · awaiting signup</div>
        </div>
      </div>
      <span class="pill pill-blue">Invited</span>
    </div>
    <div class="record-tile-meta">
      <div class="record-tile-row">
        <span class="record-tile-label">Status</span>
        <span class="record-tile-val">Awaiting registration</span>
      </div>
    </div>
    <div class="record-tile-footer">
      <span class="record-tile-label">Invitation pending</span>
    </div>
  </div>`;
}

/* ── Staff tile HTML (matches shared .record-tile layout) ────── */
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
  const name = escAttr(s.full_name || 'Pending registration');
  const licLabel = normaliseLicense(s.license_type);
  const sub  = escAttr(licLabel || s.role || (s.staff_id ? `ID: ${s.staff_id}` : 'Staff member'));
  const initials = escAttr(s.initials || (s.full_name || '?').trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase());

  const avatarEl = s.photo
    ? `<img src="${escAttr(s.photo)}" alt="${name}" class="avatar-dp"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">`
    : '';
  const initEl = `<div class="avatar-init" style="display:${s.photo ? 'none' : 'flex'}">${initials}</div>`;

  const badgeWarning = s.badge_exp && new Date(s.badge_exp) < new Date(Date.now() + 90 * 86400000)
    ? `<span class="record-tile-label" style="color:var(--amber);font-weight:600">⚠ Badge exp: ${escAttr(s.badge_exp)}</span>`
    : `<span class="record-tile-label">${s.badge_exp ? `Badge exp ${escAttr(s.badge_exp)}` : ''}</span>`;

  const noteRow = s.profile_status === 'pending'
    ? `<div class="record-tile-row"><span class="record-tile-label">Review</span><span class="record-tile-val" style="color:var(--amber)">Awaiting verification</span></div>`
    : s.profile_status === 'rejected' && (s.rejection_reasons || []).length
    ? `<div class="record-tile-row"><span class="record-tile-label">Reason</span><span class="record-tile-val" style="color:var(--red)">${escAttr((s.rejection_reasons || []).join(', '))}</span></div>`
    : s.profile_status === 'suspended'
    ? `<div class="record-tile-row"><span class="record-tile-label">Reason</span><span class="record-tile-val" style="color:var(--amber)">${escAttr(s.suspension_reason || 'Suspended')}</span></div>`
    : s.email
    ? `<div class="record-tile-row"><span class="record-tile-label">Email</span><span class="record-tile-val">${escAttr(s.email)}</span></div>`
    : '';

  return `<div class="record-tile" data-id="${s.id}" role="button" tabindex="0" title="Click to view profile">
    <div class="record-tile-head">
      <div class="record-tile-identity">
        ${avatarEl}${initEl}
        <div style="min-width:0">
          <div class="record-tile-title">${name}</div>
          <div class="record-tile-sub">${sub}</div>
        </div>
      </div>
      <span class="pill ${cfg.pill}">${cfg.label}</span>
    </div>
    <div class="record-tile-meta">
      <div class="record-tile-row">
        <span class="record-tile-label">Staff ID</span>
        <span class="record-tile-val">${escAttr(s.staff_id || '—')}</span>
      </div>
      ${noteRow}
    </div>
    <div class="record-tile-footer">
      ${badgeWarning}
      <span class="record-tile-hint">Profile →</span>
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
  populateLicenseFilter(profiles);
  const filtered = profiles.filter(matchesLicenseFilter);

  if (infoEl) {
    infoEl.textContent = staffLicenseFilter !== 'all'
      ? `${filtered.length} of ${profiles.length} staff records`
      : `${profiles.length} staff records`;
  }

  if (!filtered.length) {
    grid.innerHTML = `<div style="text-align:center;padding:40px 0;color:var(--text-3);font-size:15px">No staff records found</div>`;
    return;
  }

  const esc = s => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  const cel = (v, minW = 130, mono = false) =>
    `<td style="font-size:13px;color:var(--text-2);white-space:nowrap;min-width:${minW}px${mono ? ';font-family:monospace' : ''};padding:10px 14px">${esc(v) || '<span style="color:var(--text-3)">—</span>'}</td>`;

  /* Sort alphabetically by full_name */
  const sorted = [...filtered].sort((a, b) =>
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

  const tiles = sorted.map((s, i) => {
    const initials = (s.full_name || '?').trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase();
    const licTag   = s.license_type
      ? `<span class="pill pill-green" style="font-size:11px;text-transform:uppercase">${esc(s.license_type)}</span>`
      : '';
    const letter   = (s.full_name || '').trim()[0]?.toUpperCase();
    const anchorId = (letter && letterFirstIdx[letter] === i) ? `id="ar-letter-${letter}"` : '';
    return `
      <div ${anchorId} class="record-tile" onclick="window.openStaffDetail(${s.id})" role="button" tabindex="0" title="View full profile">
        <div class="record-tile-head">
          <div class="record-tile-identity">
            <div class="avatar-init" style="width:34px;height:34px;font-size:12px">${initials}</div>
            <div style="min-width:0">
              <div class="record-tile-title">${esc(s.full_name) || '—'}</div>
              <div class="record-tile-sub">${esc(s.staff_id || s.prefered_name || '')}</div>
            </div>
          </div>
          ${licTag}
        </div>
        <div class="record-tile-meta">
          <div class="record-tile-row">
            <span class="record-tile-label">Phone</span>
            <span class="record-tile-val">${esc(s.phone) || '—'}</span>
          </div>
          <div class="record-tile-row">
            <span class="record-tile-label">NI</span>
            <span class="record-tile-val">${esc(s.ni) || '—'}</span>
          </div>
        </div>
        <div class="record-tile-footer">
          <span class="record-tile-label">${s.dob ? `DOB ${esc(s.dob)}` : ''}</span>
          <span class="record-tile-hint">Profile →</span>
        </div>
      </div>`;
  }).join('');

  const alphaStrip = ALPHA.map(l => {
    const hasData = usedLetters.has(l);
    return `<button
      id="ar-btn-${l}"
      style="width:100%;height:26px;font-size:11.5px;font-weight:700;border:none;border-radius:6px;
             padding:0;line-height:1;transition:background .15s,color .15s;
             ${hasData ? 'color:var(--g);background:none;cursor:pointer' : 'color:var(--border-strong);background:none;cursor:default'}"
      ${hasData ? `onclick="window._arJumpLetter('${l}')"` : 'disabled'}
    >${l}</button>`;
  }).join('');

  grid.innerHTML = `
    <div style="display:flex;align-items:flex-start;gap:12px">
      <div class="tile-grid" style="flex:1;min-width:0">${tiles}</div>
      <div style="flex-shrink:0;width:36px;display:flex;flex-direction:column;align-items:stretch;
                  padding:6px 3px;gap:2px;border:1px solid var(--border);border-radius:var(--radius);
                  background:var(--surface-2);position:sticky;top:0;max-height:80vh;overflow-y:auto">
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

  grid.className = '';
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
      populateLicenseFilter(items);
    }).catch(() => {}),
    fetchPendingStaff()             .then(d => { const it = extractItems(d); setBucket('pending',   it); populateLicenseFilter(it); }).catch(() => {}),
    fetchInvitedStaff()             .then(d => { const it = extractItems(d); setBucket('invited',   it); populateLicenseFilter(it); }).catch(() => {}),
    fetchStaffByStatus('suspended') .then(d => { const it = extractItems(d); setBucket('suspended', it); populateLicenseFilter(it); }).catch(() => {}),
    fetchStaffByStatus('rejected')  .then(d => { const it = extractItems(d); setBucket('rejected',  it); populateLicenseFilter(it); }).catch(() => {}),
    fetchStaffByStatus('closed')    .then(d => { const it = extractItems(d); setBucket('closed',    it); populateLicenseFilter(it); }).catch(() => {}),
  ];

  /* update tab counts as each one resolves */
  fetches.forEach(p => p.then(() => renderStaffTabs()));

  await Promise.allSettled(fetches);
}

/* ── Init ────────────────────────────────────────────────────── */
export async function initStaffPage() {
  /* Reset to defaults so stale state from a previous visit doesn't persist */
  currentStaffTab    = 'active';
  currentStaffPage   = 1;
  staffSearchQ       = '';
  staffLicenseFilter = 'all';

  populateLicenseFilter();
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

  const licSel = document.getElementById('staff-license-filter');
  if (licSel) {
    licSel.value = 'all';
    licSel.addEventListener('change', () => {
      staffLicenseFilter = licSel.value;
      currentStaffPage   = 1;
      searchPage         = 1;
      renderStaffList();
    });
  }
}
