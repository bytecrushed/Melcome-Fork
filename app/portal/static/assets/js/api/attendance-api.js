import { apiFetch } from './client.js';
import { API }      from '../config.js';

export async function fetchAllAttendance() {
  const res = await apiFetch(API.allAttendance);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchAttendanceByDate(dateStr) {
  const res = await apiFetch(API.attendanceByDate(dateStr));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchStaffAttendance(id) {
  const res = await apiFetch(API.staffAttendance(id));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchWorkforceYearlyTrend(year) {
  const res = await apiFetch(API.workforceYearlyTrend(year));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

export async function fetchLocationFailureLogs(dateStr) {
  const res = await apiFetch(API.locationFailureLogs(dateStr));
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}
