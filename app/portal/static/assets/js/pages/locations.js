import { fetchLocations, fetchLocationById,
         searchLocations, deleteLocation }    from '../api/locations-api.js';
import { buildPagination }                   from '../utils.js';
import { showConfirm, showSuccess }          from '../ui.js';

const PAGE_SIZE = 8;
let _allLocations = [];
let _filtered     = [];
let _page         = 1;
let _searchMode   = false;
let _searchTimer  = null;

/* ── View helpers ────────────────────────────────────────────── */
function showListView() {
  document.getElementById('loc-list-view').style.display = 'block';
  document.getElementById('loc-detail').style.display   = 'none';
}
function showDetailView() {
  document.getElementById('loc-list-view').style.display = 'none';
  document.getElementById('loc-detail').style.display   = 'block';
}

/* ── Initial fetch + render ──────────────────────────────────── */
export async function renderLocations() {
  showListView();
  const grid = document.getElementById('loc-grid');
  if (!grid) return;

  grid.innerHTML = `
    <div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--text-3);font-size:14px">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
           style="animation:spin .8s linear infinite;margin-right:8px;vertical-align:middle">
        <path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/>
      </svg>Loading locations…
    </div>`;

  try {
    _allLocations = await fetchLocations();
  } catch (e) {
    grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--red);font-size:14px">Failed to load — ${e.message}</div>`;
    return;
  }

  _filtered   = [..._allLocations];
  _searchMode = false;
  _page       = 1;
  renderGrid();
  wireSearch();
}

/* ── Server search ───────────────────────────────────────────── */
function wireSearch() {
  const inp = document.getElementById('loc-search');
  if (!inp) return;

  inp.addEventListener('input', () => {
    clearTimeout(_searchTimer);
    const q = inp.value.trim();

    if (q.length === 0) {
      _searchMode = false;
      _filtered   = [..._allLocations];
      _page       = 1;
      renderGrid();
      return;
    }

    if (q.length < 2) return;

    _searchTimer = setTimeout(async () => {
      _searchMode = true;
      const grid  = document.getElementById('loc-grid');
      if (grid) grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:40px 0;color:var(--text-3);font-size:14px">Searching…</div>`;
      try {
        _filtered = await searchLocations(q);
      } catch {
        /* fall back to client-side filter on error */
        _filtered = _allLocations.filter(l =>
          l.place_name.toLowerCase().includes(q.toLowerCase()) ||
          l.postcode.toLowerCase().includes(q.toLowerCase())   ||
          l.company.toLowerCase().includes(q.toLowerCase())
        );
      }
      _page = 1;
      renderGrid();
    }, 350);
  });
}

/* ── Render grid from current _filtered set ──────────────────── */
function renderGrid() {
  const grid  = document.getElementById('loc-grid');
  if (!grid) return;

  const total = _filtered.length;
  const start = (_page - 1) * PAGE_SIZE;
  const slice = _filtered.slice(start, start + PAGE_SIZE);

  const countEl = document.getElementById('loc-count-label');
  if (countEl) countEl.textContent = `${total} location${total !== 1 ? 's' : ''}`;

  if (slice.length === 0) {
    grid.innerHTML = `<div style="grid-column:1/-1;text-align:center;padding:60px 0;color:var(--text-3);font-size:14px">No locations found</div>`;
    buildPagination('loc-pg-btns', null, 1, 0, PAGE_SIZE, () => {});
    return;
  }

  grid.innerHTML = slice.map((l, i) => locationCardHTML(l, start + i)).join('');

  buildPagination('loc-pg-btns', null, _page, total, PAGE_SIZE,
    p => { _page = p; renderGrid(); });
}

/* ── Location card ───────────────────────────────────────────── */
function locationCardHTML(l, index) {
  const imageEl = l.picture
    ? `<img src="${l.picture}" alt="${l.place_name}"
            style="width:52px;height:52px;border-radius:10px;object-fit:cover;flex-shrink:0;border:1px solid var(--border)"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">`
    : '';
  const iconEl = `<div class="loc-icon" style="${l.picture ? 'display:none' : ''}">
    <svg width="22" height="22" viewBox="0 0 16 16" fill="none" stroke="#004F4F" stroke-width="1.5">
      <path d="M8 1.5C5.5 1.5 3.5 3.5 3.5 6c0 3.5 4.5 8.5 4.5 8.5S12.5 9.5 12.5 6c0-2.5-2-4.5-4.5-4.5z"/>
      <circle cx="8" cy="6" r="1.5"/>
    </svg>
  </div>`;

  return `
    <div class="loc-card" style="cursor:pointer" onclick="window.openLocationDetail(${l.id})"
         title="Click to view details">
      ${imageEl}${iconEl}
      <div style="flex:1;min-width:0">
        <div class="loc-name">${l.place_name}</div>
        <div class="loc-addr">${[l.address, l.postcode].filter(Boolean).join(', ')}</div>
        <div class="loc-meta">
          ${l.company ? `<span style="font-weight:500;color:var(--text-2)">${l.company}</span>` : ''}
        </div>
      </div>
      <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="var(--text-3)" stroke-width="1.8" style="flex-shrink:0;align-self:center"><path d="M6 3l5 5-5 5"/></svg>
    </div>`;
}

/* ── Detail panel ────────────────────────────────────────────── */
let _currentLocation = null;

window.openLocationDetail = async function (id) {
  showDetailView();
  const panel = document.getElementById('loc-detail');

  /* show with cached data immediately */
  const cached = _allLocations.find(l => l.id === id) || _filtered.find(l => l.id === id);
  if (cached) renderDetail(cached, true);
  else panel.innerHTML = `<div style="text-align:center;padding:80px 0;color:var(--text-3)">Loading…</div>`;

  /* fetch fresh data from API */
  try {
    const fresh = await fetchLocationById(id);
    _currentLocation = fresh;
    renderDetail(fresh, false);
  } catch (e) {
    if (!cached) panel.innerHTML = `<div style="text-align:center;padding:80px 0;color:var(--red);font-size:14px">Failed to load — ${e.message}</div>`;
  }
};

function renderDetail(l, isLoading) {
  _currentLocation = l;
  const panel = document.getElementById('loc-detail');

  const mapsUrl = l.latitude && l.longitude
    ? `https://www.google.com/maps?q=${l.latitude},${l.longitude}`
    : null;

  const heroImg = l.picture
    ? `<img src="${l.picture}" alt="${l.place_name}"
            style="width:100%;max-height:280px;object-fit:cover;border-radius:var(--radius-lg) var(--radius-lg) 0 0;display:block"
            onerror="this.style.display='none'">`
    : '';

  panel.innerHTML = `
    <div style="display:flex;align-items:center;gap:10px;margin-bottom:20px">
      <button class="btn btn-sm btn-ghost" onclick="window.showLocationList()"
              style="display:flex;align-items:center;gap:6px">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 3L5 8l5 5"/></svg>
        Back to locations
      </button>
      <span style="color:var(--text-3);font-size:13px">/ ${l.place_name}</span>
    </div>

    <div class="card" style="padding:0;overflow:hidden">
      ${heroImg}
      <div style="padding:24px 28px">
        <div style="display:flex;align-items:flex-start;justify-content:space-between;flex-wrap:wrap;gap:16px">
          <div>
            <div style="font-size:22px;font-weight:700;color:var(--text);margin-bottom:6px">${l.place_name}</div>
            ${l.address ? `<div style="font-size:15px;color:var(--text-2);margin-bottom:3px">${l.address}</div>` : ''}
            <div style="font-size:14px;color:var(--text-3)">${l.postcode}</div>
            ${l.company ? `<div style="margin-top:8px"><span class="pill pill-green">${l.company}</span></div>` : ''}
          </div>
          <div style="display:flex;gap:8px;flex-wrap:wrap">
            ${isLoading ? '' : `
              <button class="btn btn-sm" onclick="window.openEditLocationModal()">
                <svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M11 2l3 3-8 8H3v-3L11 2z"/></svg>
                Edit
              </button>
              <button class="btn btn-sm btn-danger" onclick="window.confirmDeleteLocation(${l.id})">
                <svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M3 3l10 10M13 3L3 13"/></svg>
                Delete
              </button>`}
          </div>
        </div>
      </div>
    </div>

    <div style="display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:16px">
      <div class="card">
        <div class="card-header" style="margin-bottom:8px"><div class="card-title">Location details</div></div>
        ${detailRow('Place name', l.place_name)}
        ${detailRow('Address', l.address)}
        ${detailRow('Postcode', l.postcode)}
        ${detailRow('Company', l.company)}
      </div>
      <div class="card">
        <div class="card-header" style="margin-bottom:8px"><div class="card-title">GPS coordinates</div></div>
        ${detailRow('Latitude',  l.latitude  != null ? l.latitude  : null)}
        ${detailRow('Longitude', l.longitude != null ? l.longitude : null)}
        ${mapsUrl ? `
          <div style="margin-top:14px">
            <a href="${mapsUrl}" target="_blank" rel="noopener"
               class="btn btn-sm" style="text-decoration:none">
              <svg width="13" height="13" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M8 1.5C5.5 1.5 3.5 3.5 3.5 6c0 3.5 4.5 8.5 4.5 8.5S12.5 9.5 12.5 6c0-2.5-2-4.5-4.5-4.5z"/><circle cx="8" cy="6" r="1.5"/></svg>
              View on Maps
            </a>
          </div>` : ''}
      </div>
    </div>`;
}

function detailRow(label, value) {
  if (value == null || value === '') return '';
  return `<div style="display:flex;justify-content:space-between;padding:8px 0;border-bottom:1px solid #f0f4f1;font-size:14px">
    <span style="color:var(--text-3)">${label}</span>
    <span style="font-weight:500;text-align:right;max-width:60%">${value}</span>
  </div>`;
}

/* ── Back to list ─────────────────────────────────────────────── */
window.showLocationList = function () {
  showListView();
  _currentLocation = null;
};

/* ── Edit modal ──────────────────────────────────────────────── */
window.openEditLocationModal = function () {
  const l = _currentLocation;
  if (!l) return;
  window._currentLocationForEdit = l;  // expose for app.js handler

  const set = (id, val) => {
    const el = document.getElementById(id);
    if (el && val != null) el.value = val;
  };

  set('loc-edit-place-name', l.place_name);
  set('loc-edit-address',    l.address);
  set('loc-edit-postcode',   l.postcode);
  set('loc-edit-company',    l.company);
  set('loc-edit-latitude',   l.latitude);
  set('loc-edit-longitude',  l.longitude);

  /* reset error + photo preview */
  const errEl = document.getElementById('loc-edit-error');
  if (errEl) errEl.style.display = 'none';
  const status = document.getElementById('loc-edit-postcode-status');
  if (status) { status.textContent = ''; status.style.display = 'none'; }

  /* show existing photo if any */
  const img  = document.getElementById('loc-edit-photo-img');
  const prev = document.getElementById('loc-edit-photo-preview');
  if (l.picture && img && prev) { img.src = l.picture; prev.style.display = 'block'; }
  else if (prev) prev.style.display = 'none';

  const picInput = document.getElementById('loc-edit-picture-input');
  if (picInput) picInput.value = '';

  openModal('modal-edit-location');
};

/* ── Confirm delete ──────────────────────────────────────────── */
window.confirmDeleteLocation = function (id) {
  const l = _currentLocation || _allLocations.find(x => x.id === id);
  if (!l) return;
  showConfirm({
    title:        'Delete location',
    message:      'This will permanently remove the location from the directory.',
    detail:       `${l.place_name}  ·  ${l.postcode}`,
    confirmLabel: 'Delete',
    variant:      'danger',
    onConfirm:    async () => {
      try {
        await deleteLocation(id);
        _allLocations = _allLocations.filter(x => x.id !== id);
        _filtered     = _filtered.filter(x => x.id !== id);
        showLocationList();
        renderGrid();
        showSuccess('Location deleted', `${l.place_name} has been removed from the directory.`, 'warning');
      } catch (e) {
        showSuccess('Error', e.message || 'Failed to delete location.', 'warning');
      }
    }
  });
};

/* ── Prepend newly created location ──────────────────────────── */
export function prependLocation(location) {
  _allLocations.unshift(location);
  _filtered = [..._allLocations];
  _page     = 1;
  renderGrid();
}

/* ── Update location in-memory after edit ────────────────────── */
export function updateLocationInList(updated) {
  const idx = _allLocations.findIndex(l => l.id === updated.id);
  if (idx > -1) _allLocations[idx] = updated;
  const fidx = _filtered.findIndex(l => l.id === updated.id);
  if (fidx > -1) _filtered[fidx] = updated;
  _currentLocation = updated;
  renderDetail(updated, false);
}

export { showListView };
