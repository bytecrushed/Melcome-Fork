/* Bucket-based store — one entry per status tab */
const _buckets = {};  // { active: [...], pending: [...], ... }
const _metas   = {};  // { active: { total, page, ... }, pending: { total } }

/* ── Normalise ───────────────────────────────────────────────── */
const LICENSE_LABELS = { sia: 'SIA', steward: 'Steward', supervisor: 'Supervisor' };

function formatLicense(raw) {
  if (!raw) return null;
  return LICENSE_LABELS[raw.toLowerCase()] || (raw.charAt(0).toUpperCase() + raw.slice(1));
}

function toInitials(name) {
  if (!name) return '?';
  const parts = name.trim().split(/\s+/);
  return (parts[0][0] + (parts.length > 1 ? parts[parts.length - 1][0] : '')).toUpperCase();
}

const STATUS_MAP = {
  confirmed: 'active',
  verified: 'active',
  reviewing: 'pending',
  incomplete: 'rejected',
};

function normalise(item, defaultStatus = 'active') {
  const rawStatus = item.profile_status ?? defaultStatus;
  return {
    ...item,
    full_name:         item.full_name?.trim() || null,
    photo:             item.profile_pic || null,
    initials:          toInitials(item.full_name),
    color:             '#038992',
    profile_status:    STATUS_MAP[rawStatus] || rawStatus,
    license_type:      formatLicense(item.license_type),
    license_type_raw:  item.license_type ? item.license_type.toLowerCase() : null,
    role:              formatLicense(item.license_type) ?? 'Staff',
    verification:      item.verification ?? {},
  };
}

/* ── Write ───────────────────────────────────────────────────── */
export function setBucket(status, items, meta = null) {
  _buckets[status] = items.map(i => normalise(i, status));
  _metas[status]   = meta ?? { total: items.length };
}

/* ── Read ────────────────────────────────────────────────────── */
export function getBucket(status)     { return _buckets[status] ?? []; }
export function getBucketMeta(status) { return _metas[status]   ?? { total: 0 }; }
export function hasBucket(status)     { return status in _buckets; }

export function getById(id) {
  for (const items of Object.values(_buckets)) {
    const found = items.find(s => s.id === id);
    if (found) return found;
  }
  return null;
}

/* Merge a full fetched profile into an existing bucket item in-place */
export function mergeItem(id, fullData) {
  for (const items of Object.values(_buckets)) {
    const item = items.find(s => s.id === id);
    if (item) {
      Object.assign(item, normalise(fullData, item.profile_status));
      return;
    }
  }
}
