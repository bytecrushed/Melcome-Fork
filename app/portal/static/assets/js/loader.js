let _count     = 0;
let _timer     = null;
let _barEl     = null;
let _overlayEl = null;
let _visible   = false;

function mount() {
  if (_barEl) return;

  const style = document.createElement('style');
  style.textContent = `
    @keyframes _ldr-shimmer {
      0%   { background-position: 200% 0; }
      100% { background-position: -200% 0; }
    }
    @keyframes _ldr-spin { to { transform: rotate(360deg); } }

    #_ldr-bar {
      position: fixed; top: 0; left: 0; height: 3px; width: 0;
      background: linear-gradient(90deg, #038992 0%, #05a8b3 50%, #038992 100%);
      background-size: 200% 100%;
      z-index: 99999; opacity: 0;
      transition: width .25s ease, opacity .25s ease;
      pointer-events: none;
    }
    #_ldr-bar.running {
      animation: _ldr-shimmer 1.4s linear infinite;
    }
    #_ldr-overlay {
      position: fixed; inset: 0;
      background: rgba(0, 0, 0, .38);
      z-index: 99998;
      display: none; align-items: center; justify-content: center;
    }
    #_ldr-spinner {
      width: 52px; height: 52px; border-radius: 50%;
      border: 3px solid rgba(255,255,255,.25);
      border-top-color: #fff;
      animation: _ldr-spin .72s linear infinite;
    }
  `;
  document.head.appendChild(style);

  _barEl = document.createElement('div');
  _barEl.id = '_ldr-bar';
  document.body.appendChild(_barEl);

  _overlayEl = document.createElement('div');
  _overlayEl.id = '_ldr-overlay';
  _overlayEl.innerHTML = '<div id="_ldr-spinner"></div>';
  document.body.appendChild(_overlayEl);
}

function _show(withOverlay) {
  mount();
  _visible = true;
  _barEl.style.opacity = '1';
  _barEl.style.width   = '70%';
  _barEl.classList.add('running');
  if (withOverlay) _overlayEl.style.display = 'flex';
}

function _hide() {
  if (!_barEl) return;
  _visible = false;
  _barEl.style.width = '100%';
  _overlayEl.style.display = 'none';
  setTimeout(() => {
    if (_visible) return;
    _barEl.style.opacity = '0';
    _barEl.classList.remove('running');
    /* reset width after fade so next show starts from 0 */
    setTimeout(() => { if (!_visible) _barEl.style.width = '0'; }, 260);
  }, 260);
}

/* ── Page navigation ─ show immediately, no overlay ──────────── */
export function showNavLoader() {
  mount();
  _visible = true;
  _barEl.style.opacity = '1';
  _barEl.style.width   = '45%';
  _barEl.classList.add('running');
}

export function hideNavLoader() {
  _hide();
}

/* ── API calls ─ show a non-blocking progress bar on slow requests ─ */
export function apiLoadStart() {
  _count++;
  if (_count === 1 && !_timer) {
    _timer = setTimeout(() => {
      _timer = null;
      if (_count > 0) _show(false);
    }, 300);
  }
}

export function apiLoadEnd() {
  _count = Math.max(0, _count - 1);
  if (_count === 0) {
    if (_timer) {
      clearTimeout(_timer);
      _timer = null;
    } else {
      _hide();
    }
  }
}
