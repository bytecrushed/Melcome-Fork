import { API_BASE, API }                  from './config.js';
import { setTokens, clearTokens,
         getAccessToken }                from './api/client.js';

const USER_KEY = 'melcombe_user';

/* Fixed values sent with every login request */
const LOGIN_DEFAULTS = {
  user_token: 'fkSPOgb6VkNBnx_iDsOKEj:APA91bHHAuHRFP0jUtLnMdWRI_HCCwG75ynOAKKeX83Z1fdZ7mo9DYOzKKYPbooWqDuV5bcd2Czx99ypcXXeZ7MBBCz0Sf0_M34erV37GL8lowER5Qg7w6Y',
  user_os: 'web'
};

/* ── Login ───────────────────────────────────────────────────── */
export async function loginAsync(identifier, password) {
  if (!identifier.trim() || !password.trim()) {
    throw new Error('Please enter both your email and password.');
  }

  const res = await fetch(`${API_BASE}${API.login}`, {
    method:  'POST',
    headers: { 'Content-Type': 'application/json' },
    body:    JSON.stringify({ identifier: identifier.trim(), password, ...LOGIN_DEFAULTS })
  });

  if (res.status === 401 || res.status === 403) {
    throw new Error('Invalid email or password.');
  }
  if (!res.ok) {
    throw new Error('Something went wrong. Please try again.');
  }

  const data = await res.json();
  setTokens(data.access_token, data.refresh_token);

  /* Store display data from response for use in UI */
  localStorage.setItem(USER_KEY, JSON.stringify({
    user_id:   data.user_id,
    full_name: data.full_name?.trim() || 'User',
    role:      data.role || 'staff',
    pic:       data.pic || null,
    profile_status: data.profile_status || null
  }));
}

/* ── Session ─────────────────────────────────────────────────── */
export function isLoggedIn() {
  return !!getAccessToken();
}

export function getSession() {
  const raw = localStorage.getItem(USER_KEY);
  return raw ? JSON.parse(raw) : null;
}

export function logout() {
  clearTokens();
  localStorage.removeItem(USER_KEY);
}
