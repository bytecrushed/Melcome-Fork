const MONTHS = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

const MONTH_RANGE = 12;

function monthValue(year, month) {
  return `${year}-${String(month + 1).padStart(2, '0')}`;
}

function daysInMonth(year, month) {
  return new Date(year, month + 1, 0).getDate();
}

export function renderMonthDaySelector(container, dateStr, onChange, idPrefix) {
  const selectedDate = new Date(`${dateStr}T00:00:00`);
  if (Number.isNaN(selectedDate.getTime())) {
    throw new Error(`Invalid date for month/day selector: ${dateStr}`);
  }

  const selectedYear = selectedDate.getFullYear();
  const selectedMonth = selectedDate.getMonth();
  const selectedDay = selectedDate.getDate();
  const today = new Date();
  const monthOffset = (selectedYear - today.getFullYear()) * 12 + selectedMonth - today.getMonth();
  const firstOffset = Math.min(-MONTH_RANGE, monthOffset);
  const lastOffset = Math.max(MONTH_RANGE, monthOffset);
  const monthOptions = [];

  for (let offset = firstOffset; offset <= lastOffset; offset += 1) {
    const date = new Date(today.getFullYear(), today.getMonth() + offset, 1);
    monthOptions.push(
      `<option value="${monthValue(date.getFullYear(), date.getMonth())}">${MONTHS[date.getMonth()]} ${date.getFullYear()}</option>`
    );
  }

  container.innerHTML = `
    <div class="shift-date-picker-row">
      <label for="${idPrefix}-month">Month
        <select id="${idPrefix}-month" aria-label="Select month">${monthOptions.join('')}</select>
      </label>
      <label for="${idPrefix}-day">Day
        <select id="${idPrefix}-day" aria-label="Select day"></select>
      </label>
    </div>`;

  const monthSelect = document.getElementById(`${idPrefix}-month`);
  const daySelect = document.getElementById(`${idPrefix}-day`);
  monthSelect.value = monthValue(selectedYear, selectedMonth);

  function populateDays(year, month, day) {
    const count = daysInMonth(year, month);
    daySelect.innerHTML = Array.from({ length: count }, (_, index) => {
      const value = index + 1;
      return `<option value="${value}">${value}</option>`;
    }).join('');
    daySelect.value = String(Math.min(day, count));
    return Number(daySelect.value);
  }

  populateDays(selectedYear, selectedMonth, selectedDay);

  monthSelect.addEventListener('change', () => {
    const [year, month] = monthSelect.value.split('-').map(Number);
    const day = populateDays(year, month - 1, Number(daySelect.value));
    onChange(`${monthValue(year, month - 1)}-${String(day).padStart(2, '0')}`);
  });

  daySelect.addEventListener('change', () => {
    onChange(`${monthSelect.value}-${String(Number(daySelect.value)).padStart(2, '0')}`);
  });
}
