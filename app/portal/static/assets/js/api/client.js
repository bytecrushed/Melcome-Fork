import { API_BASE, API } from '../config.js';
import { apiLoadStart, apiLoadEnd } from '../loader.js';

const ACCESS_KEY  = 'melcombe_access_token';
const REFRESH_KEY = 'melcombe_refresh_token';

/* ── Token helpers ───────────────────────────────────────────── */
export function getAccessToken()  { return localStorage.getItem(ACCESS_KEY);  }
export function getRefreshToken() { return localStorage.getItem(REFRESH_KEY); }

export function setTokens(access, refresh) {
  localStorage.setItem(ACCESS_KEY, access);
  if (refresh) localStorage.setItem(REFRESH_KEY, refresh);
}

export function clearTokens() {
  localStorage.removeItem(ACCESS_KEY);
  localStorage.removeItem(REFRESH_KEY);
  localStorage.removeItem('melcombe_user');
}

/* ── Force-logout callback set by app.js after boot ─────────── */
let _onForceLogout = null;
export function setForceLogoutHandler(fn) { _onForceLogout = fn; }

function forceLogout() {
  clearTokens();
  if (_onForceLogout) _onForceLogout();
}

/* ── Refresh JWT ─────────────────────────────────────────────── */
let _refreshing = null;

async function tryRefresh() {
  if (_refreshing) return _refreshing;

  _refreshing = (async () => {
    try {
      const res = await fetch(`${API_BASE}${API.refresh}`, {
        method:  'POST',
        headers: { 'Content-Type': 'application/json' },
        body:    JSON.stringify({ refresh_token: getRefreshToken() })
      });
      if (!res.ok) return false;
      const data = await res.json();
      setTokens(data.access_token, data.refresh_token ?? getRefreshToken());
      return true;
    } catch {
      return false;
    } finally {
      _refreshing = null;
    }
  })();

  return _refreshing;
}

/* ── Central fetch wrapper ───────────────────────────────────── */
export async function apiFetch(path, options = {}) {
  const makeHeaders = () => ({
    ...(options.body instanceof FormData ? {} : { 'Content-Type': 'application/json' }),
    ...(getAccessToken() ? { Authorization: `Bearer ${getAccessToken()}` } : {}),
    ...(options.headers ?? {}),
  });

  apiLoadStart();
  try {
    let res = await fetch(`${API_BASE}${path}`, {
      ...options,
      headers: makeHeaders()
    });

    /* 401 — try refresh once then retry */
    if (res.status === 401) {
      const ok = await tryRefresh();
      if (ok) {
        res = await fetch(`${API_BASE}${path}`, {
          ...options,
          headers: makeHeaders()
        });
      } else {
        forceLogout();
        throw new Error('Session expired. Please sign in again.');
      }
    }

    /* 403 — access denied / token blacklisted, kick to login */
    if (res.status === 403) {
      forceLogout();
      throw new Error('Access denied. Please sign in again.');
    }

    return res;
  } finally {
    apiLoadEnd();
  }
}
