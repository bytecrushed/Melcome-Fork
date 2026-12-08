/* ============================================================
   ui.js  –  Shared UI utilities: success modal, generic confirm
   ============================================================ */

/* ════════════════════════════════════════════
   SUCCESS MODAL
════════════════════════════════════════════ */
let _successCallback = null;

const SUCCESS_VARIANTS = {
  success: '',
  warning: 'variant-amber',
  info:    'variant-info'
};

export function showSuccess(title, message, variant = 'success', onDone = null) {
  const backdrop = document.getElementById('modal-success');
  if (!backdrop) {
    /* Modal not yet loaded — fall back to a toast if available */
    if (typeof window.showToast === 'function') window.showToast(title, message);
    else console.warn('showSuccess: modal-success not in DOM', title, message);
    if (onDone) onDone();
    return;
  }

  const titleEl   = document.getElementById('success-title');
  const messageEl = document.getElementById('success-message');
  if (titleEl)   titleEl.textContent   = title;
  if (messageEl) messageEl.textContent = message;

  const modalEl = backdrop.querySelector('.success-modal');
  if (modalEl) {
    modalEl.className = 'modal success-modal';
    if (SUCCESS_VARIANTS[variant]) modalEl.classList.add(SUCCESS_VARIANTS[variant]);
  }

  _successCallback = onDone || null;
  backdrop.classList.add('open');
}

export function closeSuccessModal() {
  const backdrop = document.getElementById('modal-success');
  if (!backdrop) return;
  backdrop.classList.remove('open');
  if (_successCallback) { _successCallback(); _successCallback = null; }
}

window.closeSuccessModal = closeSuccessModal;

/* ════════════════════════════════════════════
   GENERIC CONFIRMATION MODAL
════════════════════════════════════════════ */
let _confirmCallback = null;

const CONFIRM_ICONS = {
  danger: {
    bg:  'var(--red-bg)',
    svg: `<svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="#c62828" stroke-width="1.8" stroke-linecap="round"><path d="M3 3l10 10M13 3L3 13"/></svg>`
  },
  warning: {
    bg:  'var(--amber-bg)',
    svg: `<svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="#b45309" stroke-width="1.8"><path d="M8 2l6 11H2L8 2z"/><path d="M8 7v3M8 11.5v.5"/></svg>`
  },
  primary: {
    bg:  'var(--g3)',
    svg: `<svg width="16" height="16" viewBox="0 0 16 16" fill="none" stroke="#004F4F" stroke-width="1.8"><path d="M3 8l4 4 6-7"/></svg>`
  }
};

const CONFIRM_BTN_STYLES = {
  danger:  'background:#fff;color:#c62828;border-color:#ffcdd2',
  warning: 'background:#fffbeb;color:#92400e;border-color:#fcd34d',
  primary: 'background:var(--g);color:#fff;border-color:var(--g)'
};

/**
 * Show the generic confirmation modal.
 * @param {object} opts
 *   title         {string}   - Modal heading
 *   message       {string}   - Main body text
 *   detail        {string}   - Optional secondary text (shown in a grey box)
 *   confirmLabel  {string}   - Text on the confirm button (default: 'Confirm')
 *   variant       {string}   - 'danger' | 'warning' | 'primary'
 *   onConfirm     {Function} - Called when user clicks Confirm
 */
export function showConfirm({ title, message, detail = '', confirmLabel = 'Confirm', variant = 'danger', onConfirm }) {
  const icon    = CONFIRM_ICONS[variant]    || CONFIRM_ICONS.danger;
  const btnStyle = CONFIRM_BTN_STYLES[variant] || CONFIRM_BTN_STYLES.danger;

  /* icon */
  const iconEl = document.getElementById('generic-confirm-icon');
  iconEl.style.background = icon.bg;
  iconEl.innerHTML = icon.svg;

  /* title + message */
  document.getElementById('generic-confirm-title').textContent   = title;
  document.getElementById('generic-confirm-message').textContent = message;

  /* detail box */
  const detailEl = document.getElementById('generic-confirm-detail');
  if (detail) {
    detailEl.textContent    = detail;
    detailEl.style.display  = 'block';
  } else {
    detailEl.style.display  = 'none';
  }

  /* confirm button */
  const btn = document.getElementById('generic-confirm-btn');
  btn.textContent = confirmLabel;
  btn.setAttribute('style', btnStyle);

  _confirmCallback = onConfirm || null;
  document.getElementById('modal-confirm-generic').classList.add('open');
}

export function executeGenericConfirm() {
  document.getElementById('modal-confirm-generic').classList.remove('open');
  if (_confirmCallback) { _confirmCallback(); _confirmCallback = null; }
}

window.executeGenericConfirm = executeGenericConfirm;
