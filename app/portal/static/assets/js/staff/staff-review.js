import { getById }                          from '../store/staff-store.js';
import { verifyStaff }                      from '../api/staff-api.js';
import { showPanel, showStaffList, maskNI } from './staff-detail.js';
import { renderStaffTabs, renderStaffList } from './staff-list.js';
import { showSuccess, showConfirm }          from '../ui.js';

/* ── All API payload field keys ──────────────────────────────── */
const ALL_FIELDS = [
  'badge_pic','profile_pic','identity','ni_utr','brit_share_id','right_work','cv',
  'full_name','prefered_name','address','phone','emergency_contact','emergency_number',
  'ni','utr','share_code','dob','licence_type','badge','badge_exp',
  'driving_status','job_circumstance','work_preference','relationship_wit_cntat',
  'has_other_job','pension_payment','credit_check','history_confirmed',
  'h_s_policy','quality_policy','complaints_policy','declaration','health_questionaire',
  'complaints_policiy_doc','environmental_policy','data_protection_policy',
  'quality_policy_doc','health_safety_policy'
];

/* Maps verify-payload keys → verification.checks keys (where they differ) */
const CHECK_KEY_MAP = {
  right_work:      'right_to_wrk',
  emergency_number:'emergency_number',
};
const toCheckKey = k => CHECK_KEY_MAP[k] || k;

/* ── All fields to display, in order ─────────────────────────── */
const FIELD_DEFS = [
  /* Personal */
  { label: 'Full name',              apiKey: 'full_name',           get: s => s.full_name },
  { label: 'Preferred name',         apiKey: 'prefered_name',       get: s => s.prefered_name },
  { label: 'Date of birth',          apiKey: 'dob',                 get: s => s.dob },
  { label: 'Phone',                  apiKey: 'phone',               get: s => s.phone },
  { label: 'Address',                apiKey: 'address',             get: s => s.address },
  { label: 'NI number',              apiKey: 'ni',                  get: s => s.ni ? maskNI(s.ni) : null },
  { label: 'UTR',                    apiKey: 'utr',                 get: s => s.utr },
  { label: 'Share code',             apiKey: 'share_code',          get: s => s.share_code },
  /* Documents */
  { label: 'Right to work doc',      apiKey: 'right_work',         get: s => s.right_to_wrk },
  { label: 'Identity doc',           apiKey: 'identity',            get: s => s.identity },
  { label: 'Badge photo',            apiKey: 'badge_pic',           get: s => s.badge_pic },
  { label: 'Profile photo',          apiKey: 'profile_pic',         get: s => s.photo ? 'Uploaded' : null },
  { label: 'CV',                     apiKey: 'cv',                  get: s => s.cv },
  { label: 'NI/UTR doc',             apiKey: 'ni_utr',              get: s => s.ni_utr },
  { label: 'British / Share ID',     apiKey: 'brit_share_id',       get: s => s.brit_share_id },
  /* SIA licence */
  { label: 'Licence type',           apiKey: 'licence_type',        get: s => s.license_type },
  { label: 'Badge number',           apiKey: 'badge',               get: s => s.badge },
  { label: 'Badge expiry',           apiKey: 'badge_exp',           get: s => s.badge_exp },
  /* Employment */
  { label: 'Driving status',         apiKey: 'driving_status',      get: s => s.driving_status },
  { label: 'Job circumstance',       apiKey: 'job_circumstance',    get: s => s.job_circumstance },
  { label: 'Work preference',        apiKey: 'work_preference',     get: s => s.work_preference },
  { label: 'Has other job',          apiKey: 'has_other_job',       get: s => s.has_other_job != null ? (s.has_other_job ? 'Yes' : 'No') : null },
  { label: 'Pension payments',       apiKey: 'pension_payment',     get: s => s.pension_payments != null ? (s.pension_payments ? 'Yes' : 'No') : null },
  /* Emergency contact */
  { label: 'Emergency contact name', apiKey: 'emergency_contact',   get: s => s.emergency_cntat_name || s.emergency_cntact_name },
  { label: 'Emergency contact phone',apiKey: 'emergency_number',    get: s => s.emergency_cntact_num },
  { label: 'Relationship',           apiKey: 'relationship_wit_cntat', get: s => s.relationship_wit_cntat },
  /* Policies */
  { label: 'Credit check consent',   apiKey: 'credit_check',        get: s => s.credit_check_consent ? 'Consented' : null },
  { label: 'History confirmed',      apiKey: 'history_confirmed',   get: s => s.history_confirmed ? 'Confirmed' : null },
  { label: 'H&S policy',             apiKey: 'h_s_policy',          get: s => s.h_s_policy ? 'Agreed' : null },
  { label: 'Quality policy',         apiKey: 'quality_policy',      get: s => s.quality_policy ? 'Agreed' : null },
  { label: 'Complaints policy',      apiKey: 'complaints_policy',   get: s => s.complaints_policy ? 'Agreed' : null },
  { label: 'Declaration',            apiKey: 'declaration',         get: s => s.declaration },
  { label: 'Health questionnaire',   apiKey: 'health_questionaire', get: s => s.health_questionaire },
  { label: 'H&S policy doc',         apiKey: 'health_safety_policy',get: s => s.health_safety_policy },
  { label: 'Complaints policy doc',  apiKey: 'complaints_policiy_doc', get: s => s.complaints_policiy_doc },
  { label: 'Environmental policy',   apiKey: 'environmental_policy',get: s => s.environmental_policy },
  { label: 'Data protection policy', apiKey: 'data_protection_policy', get: s => s.data_protection_policy },
  { label: 'Quality policy doc',     apiKey: 'quality_policy_doc',  get: s => s.quality_policy_doc },
];

/* ── Per-staff state ─────────────────────────────────────────── */
const _state = {};
let _currentStaffId = null;
let _currentStaff   = null;

function initState(staffId, verification = {}) {
  if (_state[staffId] && _currentStaffId === staffId) return;
  const seed = {};
  ALL_FIELDS.forEach(f => { seed[f] = undefined; });

  if (verification.checks) {
    const c = verification.checks;
    ALL_FIELDS.forEach(f => {
      const ck  = toCheckKey(f);
      const chk = c[ck];
      if (chk) seed[f] = chk.verified ? true : chk.submitted ? undefined : undefined;
    });
  }
  _state[staffId] = seed;
}

function buildPayload(staffId, status, subject, message) {
  const st = _state[staffId] || {};
  const fields = {};
  ALL_FIELDS.forEach(f => { fields[f] = st[f] === true; });
  return { status, subject, message, ...fields };
}

function overallStatus(staffId) {
  const st   = _state[staffId] || {};
  const vals = ALL_FIELDS.map(f => st[f]);
  return vals.every(v => v === true) ? 'verified' : 'incomplete';
}

/* ── Single field row ────────────────────────────────────────── */
function fieldRow(def, s) {
  const value     = def.get(s);
  const hasValue  = value !== null && value !== undefined && value !== '';
  const staffId   = s.id;
  const v         = _state[staffId]?.[def.apiKey];
  const isApproved = v === true;
  const isRejected = v === false;

  const badge = isApproved
    ? `<span style="font-size:11px;padding:2px 9px;border-radius:10px;font-weight:600;background:#e0f2f2;color:#004F4F;flex-shrink:0">Approved</span>`
    : isRejected
    ? `<span style="font-size:11px;padding:2px 9px;border-radius:10px;font-weight:600;background:#fce8e8;color:#b91c1c;flex-shrink:0">Rejected</span>`
    : `<span style="font-size:11px;padding:2px 9px;border-radius:10px;font-weight:600;background:#fff8e1;color:#b45309;flex-shrink:0">Pending</span>`;

  const displayVal = hasValue
    ? `<span style="font-size:14px;font-weight:500;word-break:break-word">${value}</span>`
    : `<span style="font-size:13px;color:#ccc">—</span>`;

  return `
    <div style="display:flex;align-items:center;gap:10px;padding:9px 0;border-bottom:1px solid #f0f4f1">
      <span style="font-size:13px;color:var(--text-3);flex-shrink:0;width:170px">${def.label}</span>
      <span style="flex:1">${displayVal}</span>
      ${badge}
      <div style="display:flex;gap:5px;flex-shrink:0">
        <button onclick="window.approveField('${def.apiKey}',${staffId})"
          style="padding:3px 10px;border-radius:20px;font-size:11px;font-weight:600;cursor:pointer;
                 border:1.5px solid ${isApproved ? '#004F4F' : '#d1d5db'};
                 background:${isApproved ? '#004F4F' : '#fff'};
                 color:${isApproved ? '#fff' : '#999'}">✓ Approve</button>
        <button onclick="window.rejectField('${def.apiKey}',${staffId})"
          style="padding:3px 10px;border-radius:20px;font-size:11px;font-weight:600;cursor:pointer;
                 border:1.5px solid ${isRejected ? '#e53935' : '#d1d5db'};
                 background:${isRejected ? '#e53935' : '#fff'};
                 color:${isRejected ? '#fff' : '#999'}">✗ Reject</button>
      </div>
    </div>`;
}

/* ── Main render ─────────────────────────────────────────────── */
export function renderPendingReview(s) {
  _currentStaffId = s.id;
  _currentStaff   = s;
  initState(s.id, s.verification);

  const approved = ALL_FIELDS.filter(f => _state[s.id]?.[f] === true).length;
  const total    = ALL_FIELDS.length;

  const el   = document.getElementById('staff-pending-review');
  const name = s.full_name || s.email || 'Unknown';

  const avatarEl = s.photo
    ? `<img src="${s.photo}" style="width:80px;height:80px;border-radius:50%;object-fit:cover;border:3px solid var(--g4)">`
    : `<div style="width:80px;height:80px;border-radius:50%;background:${s.color};color:#fff;display:flex;align-items:center;justify-content:center;font-size:28px;font-weight:700">${s.initials}</div>`;

  el.innerHTML = `
  <div style="display:flex;align-items:center;gap:10px;margin-bottom:20px">
    <button class="btn btn-sm btn-ghost" onclick="window.showStaffList()" style="display:flex;align-items:center;gap:6px">
      <svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 3L5 8l5 5"/></svg>
      Back to staff
    </button>
    <span style="color:var(--text-3);font-size:13px">/ Pending review: ${name}</span>
  </div>

  <!-- Mobile app approval banner -->
  <div style="display:flex;align-items:center;gap:14px;padding:18px 22px;margin-bottom:20px;
              background:linear-gradient(135deg,#fff8e1 0%,#fff3cd 100%);
              border:1.5px solid #f0c36d;border-radius:12px;box-shadow:0 2px 8px rgba(245,159,0,.10)">
    <div style="flex-shrink:0;width:44px;height:44px;border-radius:50%;background:#f59f00;
                display:flex;align-items:center;justify-content:center">
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <rect x="7" y="2" width="10" height="20" rx="2"/>
        <path d="M12 18h.01"/>
      </svg>
    </div>
    <div style="flex:1">
      <div style="font-size:15px;font-weight:700;color:#92400e;margin-bottom:3px">
        Staff approval on the mobile app
      </div>
      <div style="font-size:13px;color:#b45309;line-height:1.5">
        To approve or reject this staff member, please use the <strong>Melcombe mobile app</strong>.
       
      </div>
    </div>
  </div>

  <div class="card" style="margin-bottom:20px">
    <div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:14px">
      <div style="display:flex;align-items:center;gap:18px">
        ${avatarEl}
        <div>
          <div style="font-size:19px;font-weight:700;margin-bottom:3px">${name}</div>
          <div style="font-size:14px;color:var(--text-2)">${s.license_type || '—'} &nbsp;·&nbsp; ${s.staff_id}</div>
          <div style="font-size:13px;color:var(--text-3);margin-top:2px">${s.email || ''}</div>
          <div style="margin-top:8px;font-size:13px;color:${approved === total ? '#004F4F' : '#b45309'};font-weight:600">
            ${approved} / ${total} fields approved
          </div>
        </div>
      </div>
      <div style="display:flex;gap:10px">
        <button class="btn btn-primary" id="approve-all-btn" disabled
          style="opacity:0.45;cursor:not-allowed;pointer-events:none">
          <svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 8l4 4 6-7"/></svg>
          Approve all & activate
        </button>
        <button class="btn btn-danger" disabled
          style="opacity:0.45;cursor:not-allowed;pointer-events:none">
          <svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2"><path d="M4 4l8 8M12 4l-8 8"/></svg>
          Reject
        </button>
      </div>
    </div>
  </div>`;
}

/* ── Per-field approve / reject — optimistic update ─────────── */
async function callVerify(staffId, apiKey, value) {
  if (!_state[staffId]) {
    _state[staffId] = {};
    ALL_FIELDS.forEach(f => { _state[staffId][f] = undefined; });
  }

  const previous = _state[staffId][apiKey];
  _state[staffId][apiKey] = value;

  if (_currentStaff && _currentStaff.id === staffId) {
    renderPendingReview(_currentStaff);
    showPanel('staff-pending-review');
  }

  const status  = overallStatus(staffId);
  const payload = buildPayload(staffId, status,
    value ? 'Field Approved' : 'Field Rejected',
    `${apiKey} marked as ${value ? 'approved' : 'rejected'}.`);

  try {
    await verifyStaff(staffId, payload);
  } catch (e) {
    _state[staffId][apiKey] = previous;
    if (_currentStaff && _currentStaff.id === staffId) {
      renderPendingReview(_currentStaff);
      showPanel('staff-pending-review');
    }
    showSuccess('Verification failed', e.message || 'Could not save — please try again.', 'warning');
  }
}

export function approveField(apiKey, staffId) { return callVerify(staffId, apiKey, true);  }
export function rejectField(apiKey, staffId)  { return callVerify(staffId, apiKey, false); }

/* ── Approve all ─────────────────────────────────────────────── */
export function approveStaff(id) {
  const s = getById(id);
  if (!s) return;

  showConfirm({
    title:        'Approve & activate staff',
    message:      `Approve all fields and activate ${s.full_name || 'this staff member'}?`,
    detail:       'They will be marked as active and can be assigned to shifts immediately.',
    confirmLabel: 'Approve & activate',
    variant:      'primary',
    async onConfirm() {
      const btn = document.getElementById('approve-all-btn');
      if (btn) { btn.textContent = 'Processing…'; btn.disabled = true; }

      if (!_state[id]) initState(id, s.verification);
      ALL_FIELDS.forEach(f => { _state[id][f] = true; });

      const payload = buildPayload(id, 'verified',
        'Full Verification', 'All fields verified. Staff member approved and activated.');

      try {
        await verifyStaff(id, payload);
        s.profile_status = 'active';
        s.is_active      = true;
        delete _state[id];
        showSuccess(
          'Staff member approved!',
          `${s.full_name} has been activated and can now be assigned to shifts.`,
          'success',
          () => { showStaffList(); renderStaffTabs(); renderStaffList(); }
        );
      } catch (e) {
        showSuccess('Error', e.message || 'Verification failed. Please try again.', 'warning');
        if (btn) { btn.textContent = 'Approve all & activate'; btn.disabled = false; }
      }
    },
  });
}

/* ── Reject ──────────────────────────────────────────────────── */
export function openRejectModal(id) {
  const overlay = document.getElementById('reject-modal-overlay');
  if (overlay) { overlay.style.display = 'flex'; overlay._staffId = id; }
}

export function closeRejectModal() {
  const overlay = document.getElementById('reject-modal-overlay');
  if (overlay) overlay.style.display = 'none';
}

export async function confirmReject(id) {
  const s = getById(id);
  if (!s) return;

  const btn = document.getElementById('confirm-reject-btn');
  if (btn) { btn.textContent = 'Rejecting…'; btn.disabled = true; }

  const checked = [...document.querySelectorAll('#reject-modal-overlay input[type=checkbox]:checked')]
    .map(cb => cb.value);
  const notes   = document.getElementById('reject-notes')?.value?.trim() || '';
  const message = [checked.join(', '), notes].filter(Boolean).join(' — ') || 'Application rejected by admin.';

  if (!_state[id]) initState(id, {});
  ALL_FIELDS.forEach(f => { _state[id][f] = false; });
  const payload = buildPayload(id, 'rejected', 'Application Rejected', message);

  try {
    await verifyStaff(id, payload);
    s.profile_status    = 'rejected';
    s.rejection_reasons = checked.length ? checked : ['Rejected by admin'];
    if (notes) s.rejection_notes = notes;
    delete _state[id];
    closeRejectModal();
    showSuccess(
      'Application rejected',
      `${s.full_name}'s application has been rejected.`,
      'warning',
      () => { showStaffList(); renderStaffTabs(); renderStaffList(); }
    );
  } catch (e) {
    showSuccess('Error', e.message || 'Rejection failed. Please try again.', 'warning');
    if (btn) { btn.textContent = 'Confirm rejection'; btn.disabled = false; }
  }
}
