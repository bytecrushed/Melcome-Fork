import { fetchLocations, fetchLocationById,
         searchLocations, deleteLocation }    from '../api/locations-api.js';
import { buildPagination }                   from '../utils.js';
import { createCompanyNormaliser }           from '../normalise.js';
import { showConfirm, showSuccess }          from '../ui.js';

const PAGE_SIZE = 12;
let _allLocations = [];
let _companyNorm  = createCompanyNormaliser([], '');
let _searchResults = null;
let _filtered     = [];
let _companyFilter = 'all';
let _page         = 1;
let _searchTimer  = null;
let _currentLocation = null;
let _detailRequestId = 0;

function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

/* ── Detail dialog helpers ───────────────────────────────────── */
function showListView() {
  window.closeRecordDetail();
}
function showDetailView() {
  window.openRecordDetail('Location details', () => {
    _detailRequestId += 1;
    _currentLocation = null;
  });
}

function populateCompanyFilter() {
  _companyNorm = createCompanyNormaliser(_allLocations.map(l => l.company), '');
  const companies = _companyNorm.canonicalList;

  const sel = document.getElementById('loc-company-filter');
  if (sel) {
    sel.innerHTML = `<option value="all">All companies</option>`
      + companies.map(c => `<option value="${escHtml(c)}">${escHtml(c)}</option>`).join('');
    sel.value = companies.includes(_companyFilter) ? _companyFilter : 'all';
    _companyFilter = sel.value;
  }

  /* Populate shared autocomplete datalist for Add/Edit Location modals */
  let dl = document.getElementById('loc-company-options');
  if (!dl) {
    dl = document.createElement('datalist');
    dl.id = 'loc-company-options';
    document.body.appendChild(dl);
  }
  dl.innerHTML = companies.map(c => `<option value="${escHtml(c)}"></option>`).join('');
}

function applyLocationFilters() {
  const source = _searchResults !== null ? _searchResults : _allLocations;
  _filtered = _companyFilter === 'all'
    ? [...source]
    : source.filter(l => _companyNorm.resolve(l.company) === _companyFilter);
  _page = 1;
  renderGrid();
}

/* ── Initial fetch + render ──────────────────────────────────── */
export async function renderLocations() {
  showListView();
  const grid = document.getElementById('loc-grid');
  if (!grid) return;

  grid.innerHTML = Array(6).fill(`
    <div class="sk-card" style="margin-bottom:0;padding:16px 18px">
      <div class="sk sk-title" style="width:65%;margin-bottom:10px"></div>
      <div class="sk sk-text" style="width:45%;margin-bottom:14px"></div>
      <div class="sk sk-text" style="width:80%;margin-bottom:8px"></div>
      <div class="sk sk-text-sm" style="width:55%"></div>
    </div>`).join('');

  try {
    _allLocations = await fetchLocations();
  } catch (e) {
    grid.innerHTML = `<div class="tile-error">Failed to load — ${escHtml(e.message)}</div>`;
    return;
  }

  _searchResults = null;
  _companyFilter = 'all';
  populateCompanyFilter();
  applyLocationFilters();
  wireControls();
}

/* ── Search + company filter ─────────────────────────────────── */
function wireControls() {
  const inp = document.getElementById('loc-search');
  if (inp) {
    inp.value = '';
    inp.oninput = () => {
      clearTimeout(_searchTimer);
      const q = inp.value.trim();

      if (q.length === 0) {
        _searchResults = null;
        applyLocationFilters();
        return;
      }

      /* Instant client-side filter for 1-char or while debounce waits */
      const qLow = q.toLowerCase();
      _searchResults = _allLocations.filter(l =>
        (l.place_name || '').toLowerCase().includes(qLow) ||
        (l.postcode || '').toLowerCase().includes(qLow)   ||
        (l.address || '').toLowerCase().includes(qLow)    ||
        (l.company || '').toLowerCase().includes(qLow)
      );
      applyLocationFilters();

      if (q.length < 2) return;

      _searchTimer = setTimeout(async () => {
        if ((inp.value || '').trim() !== q) return;
        try {
          _searchResults = await searchLocations(q);
          applyLocationFilters();
        } catch { /* keep client-side filter results */ }
      }, 350);
    };
  }

  const companySel = document.getElementById('loc-company-filter');
  if (companySel) {
    companySel.onchange = () => {
      _companyFilter = companySel.value;
      applyLocationFilters();
    };
  }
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
    grid.innerHTML = `<div class="tile-empty">No locations found</div>`;
    buildPagination('loc-pg-btns', null, 1, 0, PAGE_SIZE, () => {});
    return;
  }

  grid.innerHTML = slice.map((l, i) => locationTileHTML(l, start + i)).join('');

  buildPagination('loc-pg-btns', null, _page, total, PAGE_SIZE,
    p => { _page = p; renderGrid(); });
}

/* ── Location tile ───────────────────────────────────────────── */
function locationTileHTML(l) {
  const imageEl = l.picture
    ? `<img src="${escHtml(l.picture)}" alt="${escHtml(l.place_name)}"
            style="width:38px;height:38px;border-radius:8px;object-fit:cover;flex-shrink:0;border:1px solid var(--border)"
            onerror="this.style.display='none';this.nextElementSibling.style.display='flex'">`
    : '';
  const iconEl = `<div class="loc-icon" style="width:38px;height:38px;border-radius:8px;${l.picture ? 'display:none' : ''}">
    <svg width="18" height="18" viewBox="0 0 16 16" fill="none" stroke="#038992" stroke-width="1.5">
      <path d="M8 1.5C5.5 1.5 3.5 3.5 3.5 6c0 3.5 4.5 8.5 4.5 8.5S12.5 9.5 12.5 6c0-2.5-2-4.5-4.5-4.5z"/>
      <circle cx="8" cy="6" r="1.5"/>
    </svg>
  </div>`;

  return `
    <div class="record-tile" onclick="window.openLocationDetail(${l.id})" role="button" tabindex="0" title="Click to view details">
      <div class="record-tile-head">
        <div class="record-tile-identity">
          ${imageEl}${iconEl}
          <div style="min-width:0">
            <div class="record-tile-title">${escHtml(l.place_name)}</div>
            <div class="record-tile-sub">${escHtml(l.company || 'Venue')}</div>
          </div>
        </div>
        ${l.postcode ? `<span class="pill pill-gray">${escHtml(l.postcode)}</span>` : ''}
      </div>
      <div class="record-tile-meta">
        <div class="record-tile-row">
          <span class="record-tile-label">Address</span>
          <span class="record-tile-val">${escHtml(l.address || '—')}</span>
        </div>
      </div>
      <div class="record-tile-footer">
        <span class="record-tile-label">${l.latitude != null && l.longitude != null ? 'GPS set' : ''}</span>
        <span class="record-tile-hint">Details →</span>
      </div>
    </div>`;
}

/* ── Detail dialog ───────────────────────────────────────────── */
window.openLocationDetail = async function (id) {
  const requestId = ++_detailRequestId;
  showDetailView();
  const panel = document.getElementById('record-detail-content');

  /* show with cached data immediately */
  const cached = _allLocations.find(l => l.id === id) || _filtered.find(l => l.id === id);
  if (cached) renderDetail(cached, true);
  else panel.innerHTML = `<div style="text-align:center;padding:80px 0;color:var(--text-3)">Loading…</div>`;

  /* fetch fresh data from API */
  try {
    const fresh = await fetchLocationById(id);
    if (requestId !== _detailRequestId) return;
    _currentLocation = fresh;
    renderDetail(fresh, false);
  } catch (e) {
    if (requestId === _detailRequestId && !cached) {
      panel.innerHTML = `<div style="text-align:center;padding:80px 0;color:var(--red);font-size:14px">Failed to load — ${e.message}</div>`;
    }
  }
};

function renderDetail(l, isLoading) {
  _currentLocation = l;
  const panel = document.getElementById('record-detail-content');

  const mapsUrl = l.latitude && l.longitude
    ? `https://www.google.com/maps?q=${l.latitude},${l.longitude}`
    : null;

  const heroImg = l.picture
    ? `<img src="${l.picture}" alt="${l.place_name}"
            style="width:100%;max-height:280px;object-fit:cover;border-radius:var(--radius-lg) var(--radius-lg) 0 0;display:block"
            onerror="this.style.display='none'">`
    : '';

  panel.innerHTML = `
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
  set('loc-edit-color',      l.color || '#038992');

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
        if (_searchResults) _searchResults = _searchResults.filter(x => x.id !== id);
        showLocationList();
        populateCompanyFilter();
        applyLocationFilters();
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
  populateCompanyFilter();
  applyLocationFilters();
}

/* ── Update location in-memory after edit ────────────────────── */
export function updateLocationInList(updated) {
  const idx = _allLocations.findIndex(l => l.id === updated.id);
  if (idx > -1) _allLocations[idx] = updated;
  if (_searchResults) {
    const sidx = _searchResults.findIndex(l => l.id === updated.id);
    if (sidx > -1) _searchResults[sidx] = updated;
  }
  _currentLocation = updated;
  populateCompanyFilter();
  applyLocationFilters();
  renderDetail(updated, false);
}

export { showListView };
