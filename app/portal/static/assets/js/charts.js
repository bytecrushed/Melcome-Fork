/* Chart.js is loaded via CDN <script> tag and available as a global */

/* Destroy any existing Chart.js instance on a canvas before creating a new one.
   Required in SPAs where innerHTML replaces canvases between navigations. */
function destroyIfExists(canvasId) {
  const existing = Chart.getChart(canvasId);
  if (existing) existing.destroy();
}

export function initCharts() {
  Chart.defaults.color = '#d4d4d4';
  Chart.defaults.font.family = 'Satoshi';
  Chart.defaults.borderColor = 'rgba(255,255,255,.1)';
  initWeeklyChart();
  initMonthlyChart();
  initPerfLineChart();
  initDonutChart();
}

function initWeeklyChart() {
  destroyIfExists('chart-weekly');
  const ctx = document.getElementById('chart-weekly');
  if (!ctx) return;
  new Chart(ctx, {
    type: 'bar',
    data: {
      labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      datasets: [
        { label: 'On time', data: [8, 10, 9, 11, 9, 7, 9], backgroundColor: '#038992' },
        { label: 'Late',    data: [2,  1, 3,  1, 2, 2, 2], backgroundColor: '#f59f00' },
        { label: 'Absent',  data: [1,  0, 1,  0, 1, 2, 1], backgroundColor: '#e53935' }
      ]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { stacked: true, grid: { display: false }, ticks: { font: { family: 'Satoshi', size: 12 }, autoSkip: false } },
        y: { stacked: true, grid: { color: 'rgba(255,255,255,.08)' }, ticks: { font: { family: 'Satoshi', size: 12 } } }
      }
    }
  });
}

function initMonthlyChart() {
  destroyIfExists('chart-monthly');
  const ctx = document.getElementById('chart-monthly');
  if (!ctx) return;
  new Chart(ctx, {
    type: 'line',
    data: {
      labels: ['Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr'],
      datasets: [
        { label: 'Completed', data: [42, 38, 35, 44, 47, 50, 36], borderColor: '#038992', backgroundColor: 'rgba(3,137,146,.16)', tension: .4, fill: true, pointBackgroundColor: '#038992', pointRadius: 4 },
        { label: 'Missed',    data: [5,  8,  7,  4,  3,  4,  3],  borderColor: '#e53935', backgroundColor: 'rgba(229,57,53,.06)', tension: .4, fill: true, pointBackgroundColor: '#e53935', pointRadius: 4 }
      ]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { grid: { display: false }, ticks: { font: { family: 'Satoshi', size: 12 } } },
        y: { grid: { color: 'rgba(255,255,255,.08)' }, ticks: { font: { family: 'Satoshi', size: 12 } } }
      }
    }
  });
}

function initPerfLineChart() {
  destroyIfExists('chart-perf-line');
  const ctx = document.getElementById('chart-perf-line');
  if (!ctx) return;
  new Chart(ctx, {
    type: 'line',
    data: {
      labels: ['Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr'],
      datasets: [
        { label: 'On-time %', data: [78, 72, 74, 80, 84, 87, 82], borderColor: '#038992', backgroundColor: 'rgba(3,137,146,.16)', tension: .4, fill: true, pointBackgroundColor: '#038992', pointRadius: 4 },
        { label: 'Target',    data: [85, 85, 85, 85, 85, 85, 85], borderColor: '#d4d4d4', borderDash: [5, 4], tension: 0, fill: false, pointRadius: 0 }
      ]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { grid: { display: false }, ticks: { font: { family: 'Satoshi', size: 12 } } },
        y: { min: 60, max: 100, grid: { color: 'rgba(255,255,255,.08)' }, ticks: { font: { family: 'Satoshi', size: 12 }, callback: v => v + '%' } }
      }
    }
  });
}

function initDonutChart() {
  destroyIfExists('chart-donut');
  const ctx = document.getElementById('chart-donut');
  if (!ctx) return;
  new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: ['Completed', 'Late', 'No-show'],
      datasets: [{ data: [78, 14, 8], backgroundColor: ['#038992', '#f59f00', '#e53935'], borderWidth: 0, hoverOffset: 4 }]
    },
    options: {
      responsive: true, maintainAspectRatio: false,
      cutout: '68%',
      plugins: { legend: { display: false } },
      layout: { padding: 10 }
    }
  });
}
