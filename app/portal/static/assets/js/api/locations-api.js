import { API, API_BASE } from '../config.js';
import { apiFetch }      from './client.js';

/* ── Postcodes.io lookup ─────────────────────────────────────── */
export async function lookupPostcode(postcode) {
  const res  = await fetch(`https://api.postcodes.io/postcodes/${encodeURIComponent(postcode.trim())}`);
  if (!res.ok) throw new Error('Postcode not found');
  const json = await res.json();
  if (json.status !== 200 || !json.result) throw new Error('Postcode not found');
  return { latitude: json.result.latitude, longitude: json.result.longitude };
}

/* ── GET /locations (paginated, all pages) ───────────────────── */
export async function fetchLocations() {
  const first = await apiFetch(API.locations(1));
  if (!first.ok) throw new Error(`HTTP ${first.status}`);
  const json  = await first.json();

  let items      = json.data || [];
  const total    = json.total_pages || 1;

  if (total > 1) {
    const rest = await Promise.all(
      Array.from({ length: total - 1 }, (_, i) =>
        apiFetch(API.locations(i + 2))
          .then(r => r.ok ? r.json() : { data: [] })
          .then(j => j.data || [])
          .catch(() => [])
      )
    );
    items = items.concat(...rest);
  }
  return items.map(normalise);
}

/* ── GET /locations/{id} ─────────────────────────────────────── */
export async function fetchLocationById(id) {
  const res = await apiFetch(API.locationById(id));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return normalise(await res.json());
}

/* ── GET /search_locations?q= ────────────────────────────────── */
export async function searchLocations(q) {
  const res  = await apiFetch(API.searchLocations(q));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const json = await res.json();
  /* handle both paginated {data:[]} and flat array responses */
  const items = Array.isArray(json) ? json : (json.data || []);
  return items.map(normalise);
}

/* ── POST /locations ─────────────────────────────────────────── */
export async function createLocation({ place_name, address, postcode, company, latitude, longitude, color, picture }) {
  const fd = buildFormData({ place_name, address, postcode, company, latitude, longitude, color, picture });
  const res = await apiFetch(API.createLocation, { method: 'POST', body: fd });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return normalise(await res.json());
}

/* ── PUT /locations_edit/{id} ────────────────────────────────── */
export async function editLocation(id, { place_name, address, postcode, company, latitude, longitude, color, picture }) {
  const fd  = buildFormData({ place_name, address, postcode, company, latitude, longitude, color, picture });
  const res = await apiFetch(API.editLocation(id), { method: 'PUT', body: fd });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return normalise(await res.json());
}

/* ── DELETE /locations_delete/{id} ──────────────────────────── */
export async function deleteLocation(id) {
  const res = await apiFetch(API.deleteLocation(id), { method: 'DELETE', headers: {} });
  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err.detail || err.msg || `HTTP ${res.status}`);
  }
  return true;
}

/* ── Shared helpers ──────────────────────────────────────────── */
function buildFormData({ place_name, address, postcode, company, latitude, longitude, color, picture }) {
  const fd = new FormData();
  if (place_name != null) fd.append('place_name', place_name);
  if (postcode   != null) fd.append('postcode',   postcode);
  if (company    != null) fd.append('company',    company);
  if (latitude   != null) fd.append('latitude',   latitude);
  if (longitude  != null) fd.append('longitude',  longitude);
  if (address)            fd.append('address',    address);
  if (color !== undefined) fd.append('color',     color || '');
  if (picture)            fd.append('picture',    picture);
  return fd;
}

export function normalise(l) {
  return {
    id:         l.id,
    place_name: (l.place_name || '').trim(),
    address:    (l.address    || '').trim(),
    postcode:   (l.postcode   || '').trim(),
    company:    (l.company    || '').trim(),
    latitude:   l.latitude  ?? null,
    longitude:  l.longitude ?? null,
    color:      l.color || null,
    picture:    l.picture
      ? (l.picture.startsWith('http') ? l.picture : `${API_BASE}/${l.picture}`)
      : null,
  };
}
