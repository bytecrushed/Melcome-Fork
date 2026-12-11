let confirmCallback = null;

const CONFIRM_VARIANTS = {
  danger: { icon: '!', button: 'btn-danger' },
  warning: { icon: '!', button: 'btn-warning' },
  primary: { icon: '?', button: 'btn-primary' },
  success: { icon: '?', button: 'btn-primary' }
};

export function showSuccess(title, message, variant = 'success', onDone = null) {
  if (typeof window.showToast === 'function') {
    window.showToast(title, message, variant);
  } else {
    console.warn('Could not show portal notification:', title, message);
  }
  onDone?.();
}

export function showConfirm({
  title,
  message,
  detail = '',
  confirmLabel = 'Confirm',
  variant = 'danger',
  onConfirm
}) {
  const modal = document.getElementById('modal-confirm-generic');
  const icon = document.getElementById('generic-confirm-icon');
  const detailEl = document.getElementById('generic-confirm-detail');
  const button = document.getElementById('generic-confirm-btn');
  if (!modal || !icon || !detailEl || !button) {
    console.error('The shared confirmation dialog is not available.');
    return;
  }

  const style = CONFIRM_VARIANTS[variant] || CONFIRM_VARIANTS.danger;
  icon.className = `confirm-icon confirm-icon-${variant}`;
  icon.textContent = style.icon;

  document.getElementById('generic-confirm-title').textContent = title;
  document.getElementById('generic-confirm-message').textContent = message;
  detailEl.textContent = detail;
  detailEl.hidden = !detail;

  button.textContent = confirmLabel;
  button.className = `btn ${style.button}`;

  confirmCallback = onConfirm || null;
  modal.classList.add('open');
  button.focus();
}

export function executeGenericConfirm() {
  const modal = document.getElementById('modal-confirm-generic');
  modal?.classList.remove('open');
  const callback = confirmCallback;
  confirmCallback = null;
  callback?.();
}

window.executeGenericConfirm = executeGenericConfirm;
