/* ── Shared normalisation for sub-company names & SIA licence types ── */

const LICENSE_MAP = {
  sia:                 'SIA',
  cctv:                'CCTV',
  cp:                  'Close Protection',
  'close protection':  'Close Protection',
  ds:                  'Door Supervisor',
  'door supervisor':   'Door Supervisor',
  'door supervision':  'Door Supervisor',
  sg:                  'Security Guard',
  'security guard':    'Security Guard',
  'security guarding': 'Security Guard',
  steward:             'Steward',
  stewarding:          'Steward',
  supervisor:          'Supervisor',
  k9:                  'K9',
  'first aid':         'First Aid',
};

const UPPER_ACRONYMS = new Set(['SIA', 'CCTV', 'CP', 'DS', 'SG', 'NVQ', 'UK', 'K9', 'SSUK', 'VIP', 'HR', 'ID']);

/**
 * Normalises a licence type string case-insensitively into a single canonical display label.
 * e.g. "sia" / "SIA" / "Sia" -> "SIA", "door supervisor" / "Door Supervisor" -> "Door Supervisor".
 */
export function normaliseLicense(raw) {
  if (raw == null) return null;
  const cleaned = String(raw).trim().replace(/\s+/g, ' ');
  if (!cleaned) return null;
  const low = cleaned.toLowerCase();
  if (LICENSE_MAP[low]) return LICENSE_MAP[low];

  return cleaned
    .split(' ')
    .map(word => {
      const up = word.toUpperCase();
      if (UPPER_ACRONYMS.has(up)) return up;
      return word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
    })
    .join(' ');
}

/* ── Company name canonicalisation & fuzzy deduplication ─────────── */

const LEGAL_SUFFIX_RE   = /(?:[,\s]+(?:ltd|limited|llp|plc|inc|co|corp|uk))+\.?$/i;
const GENERIC_SUFFIX_RE = /(?:\s+(?:security|services|group|solutions|events|guarding|protection|management))+$/i;

function cleanCompanyDisplay(raw) {
  const s = String(raw ?? '').trim().replace(/\s+/g, ' ');
  if (!s) return '';
  const stripped = s.replace(LEGAL_SUFFIX_RE, '').trim().replace(/[,\s]+$/, '');
  return stripped || s;
}

function companyStem(raw) {
  const display = cleanCompanyDisplay(raw);
  if (!display) return '';
  const folded = display
    .toLowerCase()
    .replace(/['’`]/g, '')
    .replace(/[^a-z0-9/&\s-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  const withoutGeneric = folded.replace(GENERIC_SUFFIX_RE, '').trim();
  return withoutGeneric || folded;
}

function levenshtein(a, b) {
  if (a === b) return 0;
  const la = a.length, lb = b.length;
  if (Math.abs(la - lb) > 1) return 2;
  const prev = Array.from({ length: lb + 1 }, (_, j) => j);
  const curr = new Array(lb + 1);
  for (let i = 1; i <= la; i++) {
    curr[0] = i;
    let rowMin = curr[0];
    for (let j = 1; j <= lb; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      curr[j] = Math.min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost);
      if (curr[j] < rowMin) rowMin = curr[j];
    }
    if (rowMin > 1) return 2;
    for (let j = 0; j <= lb; j++) prev[j] = curr[j];
  }
  return prev[lb];
}

function stemsMatch(a, b) {
  if (a === b) return true;
  // Allow 1-character typo (e.g. "pavillion" vs "pavilion") only on longer stems
  if (a.length >= 6 && b.length >= 6 && levenshtein(a, b) <= 1) return true;
  return false;
}

/**
 * Given a list of raw company strings (e.g. from all locations, optionally weighted by frequency),
 * merges case/suffix/typo variants ("Melcombe Security" + "Melcombe Security Ltd",
 * "Elite" + "Elite Security", "Pavilion" + "Pavilion Security" + "Pavillion Security", etc.)
 * into a single canonical label per company.
 */
export function createCompanyNormaliser(rawNames = [], fallback = 'Other') {
  // Count cleaned display variants per stem
  const stemStats = new Map(); // stem -> { total, displays: Map<lowerDisplay, { label, count }> }

  for (const raw of rawNames) {
    const display = cleanCompanyDisplay(raw);
    const stem    = companyStem(raw);
    if (!display || !stem) continue;

    let entry = stemStats.get(stem);
    if (!entry) {
      entry = { stem, total: 0, displays: new Map() };
      stemStats.set(stem, entry);
    }
    entry.total += 1;
    const dKey = display.toLowerCase();
    const dRec = entry.displays.get(dKey) || { label: display, count: 0 };
    dRec.count += 1;
    // Prefer properly capitalised label over all-lowercase if seen
    if (dRec.label === dRec.label.toLowerCase() && display !== display.toLowerCase()) {
      dRec.label = display;
    }
    entry.displays.set(dKey, dRec);
  }

  // Sort stems by frequency desc (then shorter first) so dominant spelling anchors each fuzzy cluster
  const sortedStems = [...stemStats.values()].sort(
    (a, b) => b.total - a.total || a.stem.length - b.stem.length || a.stem.localeCompare(b.stem)
  );

  const clusters = []; // [{ anchorStem, stems: Set<string>, displays: Map<lower, { label, count }> }]
  for (const entry of sortedStems) {
    const match = clusters.find(cl =>
      [...cl.stems].some(existingStem => stemsMatch(existingStem, entry.stem))
    );
    if (match) {
      match.stems.add(entry.stem);
      for (const [k, rec] of entry.displays) {
        const prev = match.displays.get(k);
        if (prev) prev.count += rec.count;
        else match.displays.set(k, { ...rec });
      }
    } else {
      const cloned = new Map();
      for (const [k, rec] of entry.displays) cloned.set(k, { ...rec });
      clusters.push({
        anchorStem: entry.stem,
        stems: new Set([entry.stem]),
        displays: cloned,
      });
    }
  }

  // Pick one canonical display name per cluster (highest count; tie-break: cleaner/shorter non-typo)
  const stemToCanonical = new Map();
  const canonicalSet    = new Set();

  for (const cl of clusters) {
    const candidates = [...cl.displays.values()].sort(
      (a, b) => b.count - a.count || a.label.length - b.label.length || a.label.localeCompare(b.label)
    );
    const chosen = candidates[0]?.label || fallback;
    canonicalSet.add(chosen);
    for (const s of cl.stems) stemToCanonical.set(s, chosen);
  }

  const canonicalList = [...canonicalSet].sort((a, b) => a.localeCompare(b));

  function resolve(raw) {
    const stem = companyStem(raw);
    if (!stem) return fallback;
    if (stemToCanonical.has(stem)) return stemToCanonical.get(stem);
    for (const [knownStem, label] of stemToCanonical) {
      if (stemsMatch(knownStem, stem)) return label;
    }
    return cleanCompanyDisplay(raw) || fallback;
  }

  return { resolve, canonicalList };
}
