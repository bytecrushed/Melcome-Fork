/* ============================================================
   skeletons.js  –  Skeleton HTML templates per page
   Shows while page partial is being fetched (first visit only)
   ============================================================ */

function skStatCard() {
  return `<div class="sk-stat-card">
    <div class="sk sk-icon"></div>
    <div style="flex:1">
      <div class="sk sk-text-sm" style="width:60%;margin-bottom:10px"></div>
      <div class="sk sk-title" style="width:40%;margin-bottom:8px"></div>
      <div class="sk sk-text-sm" style="width:55%"></div>
    </div>
  </div>`;
}

function skTableRow(cols = 4) {
  const cells = Array.from({ length: cols }, (_, i) =>
    `<div class="sk sk-text" style="flex:${i === 0 ? 2 : 1}"></div>`
  ).join('');
  return `<div class="sk-table-row">${cells}</div>`;
}

function skTableCard(rows = 5, cols = 4) {
  return `<div class="sk-card">
    <div class="sk-card-header">
      <div style="flex:1">
        <div class="sk sk-title" style="width:200px;margin-bottom:8px"></div>
        <div class="sk sk-subtitle" style="width:140px"></div>
      </div>
      <div class="sk sk-btn" style="width:120px"></div>
    </div>
    <div class="sk sk-bar" style="width:100%;height:38px;border-radius:var(--radius);margin-bottom:18px"></div>
    ${Array.from({ length: rows }, () => `
      <div class="sk-table-row">
        <div class="sk sk-avatar sk-avatar-sm" style="flex-shrink:0"></div>
        ${Array.from({ length: cols }, (_, i) =>
          `<div class="sk sk-text" style="flex:${i === 0 ? 2 : 1}"></div>`
        ).join('')}
        <div class="sk sk-pill"></div>
      </div>`).join('')}
  </div>`;
}

function skChartCard(tall = false) {
  return `<div class="sk-card">
    <div class="sk-card-header">
      <div>
        <div class="sk sk-title" style="width:180px;margin-bottom:8px"></div>
        <div class="sk sk-subtitle" style="width:120px"></div>
      </div>
    </div>
    <div class="sk sk-bar" style="width:100%;height:${tall ? 270 : 230}px;border-radius:10px"></div>
  </div>`;
}

function skStaffCard() {
  return `<div class="sk-staff-card">
    <div class="sk sk-avatar sk-avatar-lg"></div>
    <div class="sk sk-text" style="width:80%;margin-top:4px"></div>
    <div class="sk sk-text-sm" style="width:55%"></div>
    <div class="sk sk-pill" style="margin-top:6px"></div>
  </div>`;
}

function skNotifItem() {
  return `<div class="sk-notif-item">
    <div class="sk sk-icon" style="width:38px;height:38px;border-radius:10px;flex-shrink:0"></div>
    <div style="flex:1">
      <div class="sk sk-text" style="width:85%;margin-bottom:8px"></div>
      <div class="sk sk-text" style="width:65%;margin-bottom:6px"></div>
      <div class="sk sk-text-sm" style="width:30%"></div>
    </div>
  </div>`;
}

function skLocCard() {
  return `<div class="sk-loc-card">
    <div class="sk sk-icon" style="flex-shrink:0;border-radius:12px"></div>
    <div style="flex:1">
      <div class="sk sk-title" style="width:60%;margin-bottom:8px"></div>
      <div class="sk sk-text-sm" style="width:80%;margin-bottom:6px"></div>
      <div class="sk sk-text-sm" style="width:55%;margin-bottom:12px"></div>
      <div style="display:flex;gap:8px">
        <div class="sk sk-btn" style="width:70px;height:30px"></div>
        <div class="sk sk-btn" style="width:70px;height:30px"></div>
      </div>
    </div>
  </div>`;
}

/* ── Per-page skeleton layouts ────────────────────────────────── */

function skDashboard() {
  return `
    <div class="stat-grid">
      ${skStatCard()}${skStatCard()}${skStatCard()}${skStatCard()}
    </div>
    <div class="two-col">
      ${skChartCard()} ${skChartCard()}
    </div>
    <div class="two-col">
      ${skChartCard(true)} ${skTableCard(4, 2)}
    </div>`;
}

function skStaff() {
  return `<div class="sk-card">
    <div class="sk-card-header">
      <div>
        <div class="sk sk-title" style="width:200px;margin-bottom:8px"></div>
        <div class="sk sk-subtitle" style="width:120px"></div>
      </div>
      <div class="sk sk-btn" style="width:120px"></div>
    </div>
    <div class="sk-tab-bar">
      ${Array.from({ length: 6 }, (_, i) =>
        `<div class="sk sk-btn" style="width:${70 + i * 8}px;height:38px;border-radius:8px"></div>`
      ).join('')}
    </div>
    <div class="staff-card-grid">
      ${Array.from({ length: 8 }, () => skStaffCard()).join('')}
    </div>
  </div>`;
}

function skShifts()      { return skTableCard(4, 4); }
function skAssignments() { return skTableCard(4, 4); }
function skAttendance()  {
  return `<div class="stat-grid stat-grid-3">
    ${skStatCard()}${skStatCard()}${skStatCard()}
  </div>
  ${skTableCard(5, 5)}`;
}

function skPerformance() {
  return `<div class="two-col" style="margin-bottom:18px">
    ${skChartCard(true)} ${skChartCard(true)}
  </div>
  <div class="two-col">
    <div class="sk-card">
      <div class="sk-card-header">
        <div class="sk sk-title" style="width:160px"></div>
      </div>
      ${Array.from({ length: 5 }, () => `
        <div class="sk-table-row">
          <div class="sk sk-avatar sk-avatar-sm"></div>
          <div class="sk sk-text" style="flex:1"></div>
          <div class="sk sk-text" style="width:44px"></div>
        </div>`).join('')}
    </div>
    <div class="sk-card">
      <div class="sk-card-header">
        <div class="sk sk-title" style="width:180px"></div>
      </div>
      ${Array.from({ length: 5 }, () => `
        <div style="margin-bottom:14px">
          <div class="sk sk-text" style="width:55%;margin-bottom:7px"></div>
          <div class="sk sk-bar" style="width:100%"></div>
        </div>`).join('')}
    </div>
  </div>`;
}

function skLocations() {
  return `<div class="sk-card">
    <div class="sk-card-header">
      <div>
        <div class="sk sk-title" style="width:180px;margin-bottom:8px"></div>
        <div class="sk sk-subtitle" style="width:100px"></div>
      </div>
      <div class="sk sk-btn" style="width:130px"></div>
    </div>
    <div class="sk sk-bar" style="width:100%;height:38px;border-radius:var(--radius);margin-bottom:18px"></div>
    <div style="display:grid;grid-template-columns:1fr 1fr;gap:13px">
      ${Array.from({ length: 4 }, () => skLocCard()).join('')}
    </div>
  </div>`;
}

function skNotifications() {
  return `<div class="sk-card">
    <div class="sk-card-header">
      <div>
        <div class="sk sk-title" style="width:150px;margin-bottom:8px"></div>
        <div class="sk sk-subtitle" style="width:80px"></div>
      </div>
      <div class="sk sk-btn" style="width:120px"></div>
    </div>
    ${Array.from({ length: 6 }, () => skNotifItem()).join('')}
  </div>`;
}

export function getSkeleton(page) {
  switch (page) {
    case 'dashboard':     return skDashboard();
    case 'staff':         return skStaff();
    case 'shifts':        return skShifts();
    case 'assignments':   return skAssignments();
    case 'attendance':    return skAttendance();
    case 'performance':   return skPerformance();
    case 'locations':     return skLocations();
    case 'notifications': return skNotifications();
    default:              return `<div class="sk-card"><div class="sk sk-title" style="width:200px"></div></div>`;
  }
}
