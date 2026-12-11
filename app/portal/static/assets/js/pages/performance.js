import { fetchWorkforceYearlyTrend } from '../api/attendance-api.js';

const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

let _currentYear = new Date().getFullYear();

function escHtml(str) {
  return String(str ?? '').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
}

function destroyChart(id) {
  if (typeof Chart === 'undefined') return;
  const existing = Chart.getChart(id);
  if (existing) existing.destroy();
}

/* ── Year selector ────────────────────────────────────────────── */
function buildYearSelect() {
  const sel = document.getElementById('perf-year-select');
  if (!sel) return;
  const current = new Date().getFullYear();
  const years   = [current - 2, current - 1, current, current + 1];
  sel.innerHTML = years.map(y =>
    `<option value="${y}"${y === _currentYear ? ' selected' : ''}>${y}</option>`
  ).join('');
}

/* ── Stat cards ───────────────────────────────────────────────── */
function renderStats(months) {
  const active = months.filter(m => m.attendance_rate > 0);
  const avgRate = active.length
    ? Math.round(active.reduce((s, m) => s + m.attendance_rate, 0) / active.length)
    : 0;
  const totalAbsences  = months.reduce((s, m) => s + (m.absence_count || 0), 0);
  const avgCompliance  = active.length
    ? Math.round(active.reduce((s, m) => s + (m.compliance_score || 0), 0) / active.length)
    : 0;

  const set = (id, val) => { const el = document.getElementById(id); if (el) el.textContent = val; };
  set('perf-stat-attendance',  avgRate    ? `${avgRate}%`     : '—');
  set('perf-stat-absences',    totalAbsences || '—');
  set('perf-stat-compliance',  avgCompliance ? `${avgCompliance}%` : '—');
}

/* ── Line chart: monthly attendance rate ──────────────────────── */
function renderLineChart(months) {
  destroyChart('chart-perf-line');
  const ctx = document.getElementById('chart-perf-line');
  if (!ctx || typeof Chart === 'undefined') return;

  Chart.defaults.color = '#d4d4d4';
  Chart.defaults.font.family = 'Satoshi';
  Chart.defaults.borderColor = 'rgba(255,255,255,.1)';
  new Chart(ctx, {
    type: 'line',
    data: {
      labels: months.map(m => MONTH_NAMES[m.month - 1]),
      datasets: [{
        label: 'Attendance rate %',
        data:  months.map(m => m.attendance_rate),
        borderColor: '#038992',
        backgroundColor: 'rgba(3,137,146,.16)',
        tension: .4, fill: true,
        pointBackgroundColor: '#038992', pointRadius: 4,
      }, {
        label: 'Late %',
        data:  months.map(m => m.late_percentage),
        borderColor: '#f59f00',
        backgroundColor: 'rgba(245,159,0,.06)',
        tension: .4, fill: false,
        pointBackgroundColor: '#f59f00', pointRadius: 3,
        borderDash: [4, 3],
      }]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      plugins: {
        legend: { display: true, position: 'bottom',
          labels: { font: { family: 'Satoshi', size: 12 }, usePointStyle: true, padding: 16 } }
      },
      scales: {
        x: { grid: { display: false }, ticks: { font: { family: 'Satoshi', size: 12 } } },
        y: { min: 0, max: 100,
             grid: { color: 'rgba(255,255,255,.08)' },
             ticks: { font: { family: 'Satoshi', size: 12 }, callback: v => `${v}%` } }
      }
    }
  });
}

/* ── Donut chart: avg late vs absent vs on-time ───────────────── */
function renderDonutChart(months) {
  destroyChart('chart-perf-donut');
  const ctx = document.getElementById('chart-perf-donut');
  if (!ctx || typeof Chart === 'undefined') return;

  const active = months.filter(m => m.attendance_rate > 0);
  const avgLate    = active.length ? active.reduce((s, m) => s + (m.late_percentage || 0), 0) / active.length : 0;
  const avgAbsent  = active.length ? active.reduce((s, m) => {
    const absent = m.scheduled_shifts ? (m.absence_count / m.scheduled_shifts) * 100 : 0;
    return s + absent;
  }, 0) / active.length : 0;
  const avgOnTime  = Math.max(0, 100 - avgLate - avgAbsent);

  new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: ['On time', 'Late', 'Absent'],
      datasets: [{
        data: [
          parseFloat(avgOnTime.toFixed(1)),
          parseFloat(avgLate.toFixed(1)),
          parseFloat(avgAbsent.toFixed(1))
        ],
        backgroundColor: ['#038992', '#f59f00', '#e53935'],
        borderWidth: 2, borderColor: '#26292a',
        hoverOffset: 6,
      }]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      cutout: '65%',
      plugins: {
        legend: { display: true, position: 'bottom',
          labels: { font: { family: 'Satoshi', size: 12 }, usePointStyle: true, padding: 16 } },
        tooltip: { callbacks: { label: ctx => ` ${ctx.label}: ${ctx.parsed.toFixed(1)}%` } }
      }
    }
  });
}

/* ── Performer list ───────────────────────────────────────────── */
function performerHTML(person, index, isTop) {
  const name    = escHtml(person.name || person.full_name || person.staff_id || `Staff #${person.id || index + 1}`);
  const rate    = person.attendance_rate ?? person.rate ?? null;
  const rateStr = rate !== null ? `${parseFloat(rate).toFixed(0)}%` : '—';
  const color   = isTop
    ? (rate >= 85 ? '#038992' : '#f59f00')
    : '#e53935';
  const ini = name.replace(/&amp;|&lt;|&gt;|&quot;/g, '').trim().split(/\s+/).map(w => w[0]).join('').slice(0, 2).toUpperCase() || '?';

  return `
    <div style="display:flex;align-items:center;gap:12px;padding:10px 0;
                border-bottom:1px solid var(--border)">
      <div style="width:28px;height:28px;border-radius:50%;background:${isTop ? 'var(--g3)' : 'var(--red-bg)'};
                  display:flex;align-items:center;justify-content:center;
                  font-size:12px;font-weight:700;color:${color};flex-shrink:0">${ini}</div>
      <div style="flex:1;font-size:14px;font-weight:500;color:var(--text)">${name}</div>
      <div style="font-size:14px;font-weight:700;color:${color}">${rateStr}</div>
    </div>`;
}

function renderPerformerList(id, list, isTop) {
  const el = document.getElementById(id);
  if (!el) return;
  if (!list || list.length === 0) {
    el.innerHTML = `<div style="padding:32px;text-align:center;color:var(--text-3);font-size:14px">No data available yet</div>`;
    return;
  }
  el.innerHTML = list.map((p, i) => performerHTML(p, i, isTop)).join('');
}

/* ── Fetch + render ───────────────────────────────────────────── */
async function loadYear(year) {
  _currentYear = parseInt(year);

  /* show skeleton stat values */
  ['perf-stat-attendance','perf-stat-absences','perf-stat-compliance'].forEach(id => {
    const el = document.getElementById(id);
    if (el) el.textContent = '…';
  });

  try {
    const months = await fetchWorkforceYearlyTrend(_currentYear);
    const sorted = (Array.isArray(months) ? months : []).sort((a, b) => a.month - b.month);

    renderStats(sorted);
    renderLineChart(sorted);
    renderDonutChart(sorted);

    /* aggregate top/low performers across all months */
    const topAll = sorted.flatMap(m => m.top_performers || []);
    const lowAll = sorted.flatMap(m => m.low_performers  || []);
    renderPerformerList('perf-top-list', topAll.length ? topAll : [], true);
    renderPerformerList('perf-low-list', lowAll.length ? lowAll : [], false);
  } catch (e) {
    ['perf-stat-attendance','perf-stat-absences','perf-stat-compliance'].forEach(id => {
      const el = document.getElementById(id); if (el) el.textContent = '—';
    });
    ['perf-top-list','perf-low-list'].forEach(id => {
      const el = document.getElementById(id);
      if (el) el.innerHTML = `<div style="padding:24px;color:var(--red);font-size:13px">Failed to load — ${escHtml(e.message)}</div>`;
    });
  }
}

/* ── Public entry point ───────────────────────────────────────── */
export async function renderPerformance() {
  buildYearSelect();
  await loadYear(_currentYear);
}

export { loadYear as loadPerformanceYear };
