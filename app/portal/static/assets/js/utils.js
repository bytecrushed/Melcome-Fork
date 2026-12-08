import { getById, getBucket }   from './store/staff-store.js';

export function pill(status) {
  const map = {
    'Active':   'green', 'On time':  'green', 'Complete':     'green', 'Accepted': 'green',
    'On leave': 'amber', 'Late':     'amber', 'Pending':      'amber', 'Upcoming': 'amber',
    'Inactive': 'gray',  'Absent':   'red',   'Cancelled':    'red',   'cancelled': 'red',
    'Assigned': 'blue',  'Active (shift)': 'green',
    /* shift assignment statuses */
    'ongoing':   'amber', 'Ongoing':   'amber',
    'accepted':  'blue',
    'completed': 'green', 'Completed': 'green',
    'declined':  'red',   'Declined':  'red',
    'pending':          'gray',
    'No show':          'red',
    'Missed clock out': 'amber',
    'Pending clock-in': 'gray',
  };
  const cls   = map[status] || 'gray';
  const label = status ? (status.charAt(0).toUpperCase() + status.slice(1)) : status;
  return `<span class="pill pill-${cls}">${label}</span>`;
}

export function avatarHTML(person, size = 40) {
  const style = `width:${size}px;height:${size}px;font-size:${Math.round(size * 0.35)}px`;
  if (person.photo) {
    return `<img class="avatar-dp" src="${person.photo}"
               alt="${person.name}"
               style="${style};border-radius:50%;object-fit:cover;border:2px solid #c8e6cf;flex-shrink:0"
               onerror="this.replaceWith(initHTML('${person.initials}','${person.color}',${size}))">`;
  }
  return initHTML(person.initials, person.color, size);
}

export function initHTML(initials, color, size = 40) {
  const el = document.createElement('div');
  el.className = 'avatar-init';
  el.textContent = initials;
  el.style.cssText = `width:${size}px;height:${size}px;font-size:${Math.round(size * 0.35)}px;background:${color}`;
  return el;
}

export function staffRowHTML(person, size = 40) {
  return `<div class="staff-row">
    ${avatarHTML(person, size)}
    <div>
      <div class="staff-name">${person.name}</div>
      <div class="staff-role">${person.role}</div>
    </div>
  </div>`;
}

export function findStaff(id) {
  const s = getById(id);
  if (!s) return { name: 'Unknown', role: '', initials: '??', color: '#888', photo: null };
  return {
    name:     s.full_name || s.email || 'Unknown',
    role:     s.license_type || s.role || '',
    initials: s.initials,
    color:    s.color,
    photo:    s.photo
  };
}

export function openModal(id)  { document.getElementById(id).classList.add('open');    }
export function closeModal(id) { document.getElementById(id).classList.remove('open'); }

export function buildPagination(containerId, infoId, currentPage, totalItems, pageSize, onPageChange) {
  const pages = Math.max(1, Math.ceil(totalItems / pageSize));
  const start = (currentPage - 1) * pageSize + 1;
  const end   = Math.min(currentPage * pageSize, totalItems);
  if (infoId) {
    document.getElementById(infoId).textContent =
      totalItems ? `Showing ${start}–${end} of ${totalItems}` : '';
  }

  const container = document.getElementById(containerId);
  if (!container) return;
  container.innerHTML = '';

  /* always show "Page X of Y" — find or create a sibling span in the parent */
  const parent = container.parentElement;
  if (parent) {
    let pageLabel = parent.querySelector('.pg-page-label');
    if (!pageLabel) {
      pageLabel = document.createElement('span');
      pageLabel.className = 'pg-page-label';
      parent.insertBefore(pageLabel, container);
    }
    pageLabel.textContent = pages > 0 ? `Page ${currentPage} of ${pages}` : '';
  }

  const makeArrow = (label, page, disabled) => {
    const b = document.createElement('button');
    b.className = 'pg-btn pg-arrow' + (disabled ? ' disabled' : '');
    b.disabled  = disabled;
    b.innerHTML = label;
    b.addEventListener('click', () => { if (!disabled) onPageChange(page); });
    return b;
  };

  /* ← prev */
  container.appendChild(makeArrow(
    '<svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M10 3L5 8l5 5"/></svg>',
    currentPage - 1,
    currentPage <= 1
  ));

  /* page number buttons — show a window around the current page */
  const window = 2;
  for (let i = 1; i <= pages; i++) {
    if (i !== 1 && i !== pages && Math.abs(i - currentPage) > window) {
      /* add ellipsis once per gap */
      if (i === currentPage - window - 1 || i === currentPage + window + 1) {
        const dots = document.createElement('span');
        dots.className = 'pg-dots';
        dots.textContent = '…';
        container.appendChild(dots);
      }
      continue;
    }
    const b = document.createElement('button');
    b.className = 'pg-btn' + (i === currentPage ? ' active' : '');
    b.textContent = i;
    b.addEventListener('click', () => onPageChange(i));
    container.appendChild(b);
  }

  /* → next */
  container.appendChild(makeArrow(
    '<svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 3l5 5-5 5"/></svg>',
    currentPage + 1,
    currentPage >= pages
  ));
}

export function staffByStatus(status) {
  return getBucket(status);
}

export function legendHTML(items) {
  return `<div class="chart-legend">${items.map(item =>
    `<span class="legend-item">
       <span class="legend-swatch" style="background:${item.color}"></span>${item.label}
     </span>`
  ).join('')}</div>`;
}

export function parseUKDate(dateStr) {
  if (!dateStr) return null;
  
  // If it already contains timezone info (Z or offset), parse it directly
  const hasTimezone = /Z$/i.test(dateStr) || (dateStr.includes(':') && /[+-]\d{2}(?::?\d{2})?$/.test(dateStr));
  if (hasTimezone) {
    const d = new Date(dateStr);
    return isNaN(d.getTime()) ? null : d;
  }

  const base = dateStr.replace(' ', 'T').replace(/Z$/, '').replace(/[+-]\d{2}:?\d{2}$/, '');
  
  const tempDate = new Date(base + 'Z');
  const ukStr = tempDate.toLocaleString('en-US', { timeZone: 'Europe/London', hour12: false });
  const utcStr = tempDate.toLocaleString('en-US', { timeZone: 'UTC', hour12: false });
  
  const ukDate = new Date(ukStr);
  const tempLocal = new Date(utcStr);
  
  const offsetHours = Math.round((ukDate.getTime() - tempLocal.getTime()) / 3600000);
  const sign = offsetHours >= 0 ? '+' : '-';
  const hrs = Math.abs(offsetHours).toString().padStart(2, '0');
  const offsetStr = `${sign}${hrs}:00`;
  
  const finalDate = new Date(`${base}${offsetStr}`);
  return isNaN(finalDate.getTime()) ? null : finalDate;
}

export function convertLocalToUKISO(startDate, startTime) {
  if (!startDate || !startTime) return null;
  const timeStr = startTime.length === 5 ? `${startTime}:00` : startTime;
  const d = parseUKDate(`${startDate}T${timeStr}`);
  return d ? d.toISOString() : null;
}


