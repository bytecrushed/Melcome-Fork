/* Onboarding / "fix rejected fields" form for staff.
 *
 * Backend contract (PUT /users/update/{id}, multipart): every field sent is marked
 * "submitted, unverified" and the profile moves to "reviewing". So we only send what
 * is required (first-time onboarding) or what the admin rejected (status "incomplete"). */

const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

/* key = multipart field name; check = key in verification.checks if different */
const SECTIONS = [
  { title: 'Personal information', fields: [
    { key: 'full_name', label: 'Full name', type: 'text', req: true },
    { key: 'prefered_name', label: 'Preferred name', type: 'text' },
    { key: 'dob', label: 'Date of birth', type: 'date', req: true },
    { key: 'phone', label: 'Phone number', type: 'tel', req: true },
    { key: 'address', label: 'Home address', type: 'text', req: true },
    { key: 'emergency_contact', label: 'Emergency contact name', type: 'text', req: true },
    { key: 'emergency_number', label: 'Emergency contact number', type: 'tel', req: true },
    { key: 'relationship_wit_cntat', label: 'Relationship to emergency contact', type: 'text', req: true },
    { key: 'profile_pic', label: 'Profile photo', type: 'file', accept: 'image/*', req: true },
  ] },
  { title: 'Licence & identification', fields: [
    { key: 'license_type', check: 'licence_type', label: 'Licence type', type: 'select', req: true,
      options: [['sia', 'SIA'], ['steward', 'Steward']] },
    { key: 'badge', label: 'SIA badge number', type: 'text', sia: true, req: true },
    { key: 'badge_exp', label: 'SIA badge expiry date', type: 'date', sia: true, req: true },
    { key: 'badge_pic', label: 'Photo of SIA licence (front)', type: 'file', accept: 'image/*', sia: true, req: true },
    { key: 'identity', label: 'Photo ID (passport / driving licence)', type: 'file', accept: 'image/*,application/pdf', req: true },
    { key: 'right_work', check: 'right_to_wrk', label: 'Right to work document', type: 'file', accept: 'image/*,application/pdf', req: true },
    { key: 'brit_share_id', label: 'British share ID document', type: 'file', accept: 'image/*,application/pdf' },
    { key: 'share_code', label: 'Share code', type: 'text' },
    { key: 'ni', label: 'National Insurance number', type: 'text', req: true },
    { key: 'utr', label: 'UTR number', type: 'text' },
    { key: 'ni_utr', label: 'NI / UTR document', type: 'file', accept: 'image/*,application/pdf', req: true },
    { key: 'cv', label: 'CV', type: 'file', accept: '.pdf,.doc,.docx,image/*', req: true },
  ] },
  { title: 'Work & compliance', fields: [
    { key: 'driving_status', label: 'Driving', type: 'select', options: [['drives_with_vehicle', 'I drive and have a vehicle'], ['drives_without_vehicle', 'I drive without a vehicle'], ['no_driving', 'I do not drive']] },
    { key: 'job_circumstance', label: 'Employment circumstances', type: 'select', options: [['first_job_since_april', 'First job since April'], ['only_job', 'This is my only job'], ['has_another_job', 'I have another job']] },
    { key: 'work_preference', label: 'Work preference', type: 'text' },
    { key: 'has_other_job', label: 'I have another job', type: 'bool' },
    { key: 'pension_payment', label: 'I am receiving pension payments', type: 'bool' },
    { key: 'credit_check', label: 'I consent to a credit check', type: 'bool' },
    { key: 'history_confirmed', label: 'I confirm my work history is accurate', type: 'bool', req: true },
    { key: 'h_s_policy', label: 'I have read and agree to the Health & Safety policy', type: 'bool', req: true },
    { key: 'quality_policy', label: 'I have read and agree to the Quality policy', type: 'bool', req: true },
    { key: 'complaints_policy', label: 'I have read and agree to the Complaints policy', type: 'bool', req: true },
    { key: 'declaration', label: 'Declaration document', type: 'file', accept: '.pdf,image/*', rejectedOnly: true },
    { key: 'health_questionaire', label: 'Health questionnaire', type: 'file', accept: '.pdf,image/*', rejectedOnly: true },
  ] },
];

const ENCRYPTED = { full_name: 'full_name', prefered_name: 'prefered_name', dob: 'dob', phone: 'phone', address: 'address',
  emergency_contact: 'emergency_cntact_name', emergency_number: 'emergency_cntact_num', ni: 'ni', utr: 'utr', share_code: 'share_code' };
const USER_ATTR = { pension_payment: 'pension_payments', credit_check: 'credit_check_consent' };

const checkKey = (f) => f.check || f.key;
const isRejected = (checks, f) => { const c = checks?.[checkKey(f)]; return !!c && c.submitted === true && c.verified === false; };

function currentValue(f, me) {
  if (ENCRYPTED[f.key]) return me.decrypted?.[ENCRYPTED[f.key]] ?? '';
  return me.user?.[USER_ATTR[f.key] || f.key] ?? '';
}

export const EDITABLE_STATUSES = new Set(['invited', 'pending', 'incomplete']);

/* Returns an HTML string (the form, or an explanatory message). */
export function renderProfileForm(me) {
  const status = me.user?.profile_status;
  const checks = me.verification?.checks;
  const isLicenceSia = () => String(me.user?.license_type || '').toLowerCase() === 'sia';

  if (!EDITABLE_STATUSES.has(status)) {
    const msg = {
      reviewing: 'Your details have been submitted and are being reviewed. You will be notified when the review is complete.',
      confirmed: 'Your profile is verified. Contact your administrator if something needs to change.',
    }[status] || 'Your profile cannot be edited right now. Please contact your administrator.';
    return `<a class="s-back" href="#profile">‹ Back to profile</a><div class="s-page-head"><h2>Complete profile</h2></div><div class="s-note">${esc(msg)}</div>`;
  }

  const rejectedMode = status === 'incomplete';
  let body = '';
  let count = 0;
  for (const sec of SECTIONS) {
    let inner = '';
    for (const f of sec.fields) {
      if (rejectedMode ? !isRejected(checks, f) : f.rejectedOnly) continue;
      if (f.sia && !rejectedMode) { /* shown/hidden live by licence selection */ }
      else if (f.sia && !isLicenceSia()) continue;
      count++;
      const v = currentValue(f, me);
      const attrs = `name="${f.key}"${f.req && !rejectedMode ? ' data-req="1"' : ''}`;
      const star = f.req && !rejectedMode ? ' <span style="color:var(--red)">*</span>' : '';
      const wrapAttr = f.sia && !rejectedMode ? ' data-sia="1"' : '';
      if (f.type === 'select') {
        inner += `<div class="form-group" style="margin-bottom:12px"${wrapAttr}><label>${f.label}${star}</label><select ${attrs}>
          <option value="">Select…</option>${f.options.map(([o, l]) => `<option value="${o}" ${String(v).toLowerCase() === o ? 'selected' : ''}>${l}</option>`).join('')}</select></div>`;
      } else if (f.type === 'bool') {
        inner += `<label style="display:flex;gap:10px;align-items:flex-start;margin-bottom:10px;font-size:13.5px;color:var(--text)"><input type="checkbox" style="margin-top:3px;width:auto" ${attrs} ${v === true ? 'checked' : ''}><span>${f.label}${star}</span></label>`;
      } else if (f.type === 'file') {
        inner += `<div class="form-group" style="margin-bottom:12px"${wrapAttr}><label>${f.label}${star}</label><input type="file" accept="${f.accept}" ${attrs}></div>`;
      } else {
        const val = f.type === 'date' ? String(v).slice(0, 10) : v;
        inner += `<div class="form-group" style="margin-bottom:12px"${wrapAttr}><label>${f.label}${star}</label><input type="${f.type}" value="${esc(val)}" ${attrs}></div>`;
      }
    }
    if (inner) body += `<div class="card"><div class="card-header"><div class="card-title">${sec.title}</div></div>${inner}</div>`;
  }

  if (!count) return `<a class="s-back" href="#profile">‹ Back to profile</a><div class="s-note">Nothing to update. Please contact your administrator.</div>`;
  const intro = rejectedMode
    ? 'Your administrator asked you to correct the items below. Only these items need to be resubmitted.'
    : 'Please complete your details and upload the required documents. Fields marked * are required. Files must be under 10 MB.';
  return `<a class="s-back" href="#profile">‹ Back to profile</a>
    <div class="s-page-head"><h2>${rejectedMode ? 'Update rejected items' : 'Complete your profile'}</h2></div>
    <div class="s-note">${intro}</div>
    <form id="s-onboard" data-mode="${rejectedMode ? 'rejected' : 'full'}">${body}<button class="btn btn-primary" style="width:100%;padding:11px" type="submit">Submit for review</button></form>`;
}

/* Wire the form. `submit(FormData)` should PUT it; `onDone()` runs after success. */
export function wireProfileForm(root, { submit, onDone, toast }) {
  const form = root.querySelector('#s-onboard');
  if (!form) return;
  const rejectedMode = form.dataset.mode === 'rejected';

  const licence = form.elements.license_type;
  const syncSia = () => {
    const isSia = !licence || licence.value === 'sia';
    form.querySelectorAll('[data-sia]').forEach((el) => {
      el.style.display = isSia ? '' : 'none';
      el.querySelectorAll('input,select').forEach((i) => { i.disabled = !isSia; });
    });
  };
  if (licence && !rejectedMode) { licence.addEventListener('change', syncSia); syncSia(); }

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData();
    let missing = null;
    for (const el of form.elements) {
      if (!el.name || el.disabled) continue;
      if (el.type === 'file') {
        const file = el.files[0];
        if (file) {
          if (file.size > 10 * 1024 * 1024) return toast(`${file.name} is larger than 10 MB`, true);
          fd.append(el.name, file);
        } else if (rejectedMode || el.dataset.req) missing ||= el;
      } else if (el.type === 'checkbox') {
        if (el.dataset.req && !el.checked) missing ||= el;
        fd.append(el.name, el.checked ? 'true' : 'false');
      } else {
        const val = el.value.trim();
        if (val) fd.append(el.name, val);
        else if (rejectedMode || el.dataset.req) missing ||= el;
      }
    }
    if (missing) {
      missing.scrollIntoView({ block: 'center' });
      return toast('Please complete all required fields', true);
    }
    const btn = form.querySelector('button[type=submit]');
    btn.disabled = true; btn.textContent = 'Submitting…';
    try {
      await submit(fd);
      toast('Submitted for review');
      onDone();
    } catch (err) {
      toast(err.message, true);
      btn.disabled = false; btn.textContent = 'Submit for review';
    }
  });
}
